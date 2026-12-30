const { randomInt } = require("crypto");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const { FieldValue, Timestamp } = require("firebase-admin/firestore");

/**
 * A shop's own delivery riders.
 *
 *   RiderInvites/{id}              an invitation, waiting for the rider's answer
 *   ShopRiders/{shopId}_{riderId}  a rider who accepted; the document existing
 *                                  is what lets them see that shop's open orders
 *
 * Both are created only here. A shop can end the arrangement, and a rider can
 * leave, by deleting the ShopRiders document (see firestore.rules).
 */

const SHOP_MANAGER_ROLES = new Set(["ADMIN", "SUPERADMIN", "COUNTRY_HEAD", "MERCHANT"]);
const MAX_PENDING_INVITES = 25;
const INVITE_DAYS = 14;
// No 0/O, 1/I/L: the code is read out and typed by hand.
const CODE_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
const CODE_LENGTH = 8;

const shopRiderId = (shopId, riderId) => `${shopId}_${riderId}`;

function newCode() {
  return Array.from({ length: CODE_LENGTH }, () => CODE_ALPHABET[randomInt(CODE_ALPHABET.length)]).join("");
}

function text(value, maxLength) {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

const isRider = (user) => !!user && user.userType === "RIDER";

/** Approval switched off by a platform admin, as opposed to never given. */
const isSuspended = (user) => user.riderApproved === false;

/** Whether this rider currently works for the shop. */
async function isRiderOfShop(db, user, shopId, riderId) {
  if (!isRider(user) || isSuspended(user)) return false;
  return (await db.collection("ShopRiders").doc(shopRiderId(shopId, riderId)).get()).exists;
}

/** Online riders of the shop, with the token pushes go to. */
async function onlineShopRiders(db, shopId) {
  const team = await db.collection("ShopRiders").where("shopId", "==", shopId).get();
  if (team.empty) return [];
  const ids = team.docs.map((d) => d.data().riderId);
  const [ops, users] = await Promise.all(
    ["Riders", "Users"].map((name) => db.getAll(...ids.map((id) => db.collection(name).doc(id))))
  );
  return ids
    .map((uid, i) => ({ uid, ops: ops[i].data(), user: users[i].data() }))
    .filter(({ ops: o, user }) =>
      o && o.isOnline === true && typeof o.fcmToken === "string" && o.fcmToken.length > 0 &&
      isRider(user) && !isSuspended(user))
    .map(({ uid, ops: o }) => ({ uid, token: o.fcmToken }));
}

/** The shop, if the caller manages it. Same test as canManageShop() in firestore.rules. */
async function requireManagedShop(db, uid, shopId) {
  const [user, shop] = await Promise.all([
    db.collection("Users").doc(uid).get(),
    db.collection("Shops").doc(shopId).get(),
  ]);
  const role = user.exists ? user.data().userType : null;
  const data = shop.data() || {};
  const owns = role === "SHOP_ADMIN" &&
    (data.shopAdmin === uid || (data.additionalAdmins || []).includes(uid));
  if (!shop.exists || !(SHOP_MANAGER_ROLES.has(role) || owns)) {
    throw new HttpsError("permission-denied", "You can only invite riders to your own shop.");
  }
  return data;
}

/**
 * Invites someone to deliver for a shop, by email or phone. Returns a code for
 * the shop to pass on. It never says whether the person already has a rider
 * account.
 */
exports.inviteShopRider = onCall(async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required.");
  const data = request.data || {};
  const shopId = text(data.shopId, 200);
  const name = text(data.name, 80);
  const email = text(data.email, 254).toLowerCase();
  const phone = text(data.phone, 20);
  if (!shopId || shopId.includes("/")) throw new HttpsError("invalid-argument", "shopId is required.");
  if (!email && !phone) throw new HttpsError("invalid-argument", "Enter an email address or a phone number.");
  if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError("invalid-argument", "Enter a valid email address.");
  }
  if (phone && !/^\+?[\d\s()-]{7,20}$/.test(phone)) {
    throw new HttpsError("invalid-argument", "Enter a valid phone number.");
  }

  const db = admin.firestore();
  const shop = await requireManagedShop(db, request.auth.uid, shopId);
  const invites = db.collection("RiderInvites");
  const mine = invites.where("shopId", "==", shopId);
  const now = Date.now();

  // In a transaction, so quick repeated calls can't go past the limit.
  return db.runTransaction(async (tx) => {
    const open = (await tx.get(mine)).docs.filter((d) => {
      const i = d.data();
      return i.status === "pending" && i.expiresAt.toMillis() > now;
    });
    const same = open.find((d) => d.data().email === email && d.data().phone === phone);
    if (same) return { inviteId: same.id, code: same.data().code };
    if (open.length >= MAX_PENDING_INVITES) {
      throw new HttpsError("resource-exhausted",
        "Too many invitations are waiting for an answer. Cancel some first.");
    }
    const ref = invites.doc();
    const code = newCode();
    tx.set(ref, {
      shopId,
      shopName: text(shop.name, 120) || "Shop",
      name,
      email,
      phone,
      code,
      status: "pending",
      invitedBy: request.auth.uid,
      createdAt: FieldValue.serverTimestamp(),
      expiresAt: Timestamp.fromMillis(now + INVITE_DAYS * 24 * 60 * 60 * 1000),
    });
    return { inviteId: ref.id, code };
  });
});

/**
 * A rider's answer to an invitation. They prove it is theirs with its code, or
 * by being signed in with the confirmed email address it was sent to.
 */
exports.respondToShopInvite = onCall(async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required.");
  const riderId = request.auth.uid;
  const data = request.data || {};
  const code = text(data.code, 40).toUpperCase().replace(/[^A-Z0-9]/g, "");
  const inviteId = text(data.inviteId, 200);
  const accept = data.accept !== false;
  if (!code && (!inviteId || inviteId.includes("/"))) {
    throw new HttpsError("invalid-argument", "Enter the code from the shop.");
  }

  const db = admin.firestore();
  const notFound = () =>
    new HttpsError("not-found", "This invitation isn't valid any more. Ask the shop for a new one.");

  let ref;
  if (code) {
    const match = await db.collection("RiderInvites").where("code", "==", code).limit(1).get();
    if (match.empty) throw notFound();
    ref = match.docs[0].ref;
  } else {
    ref = db.collection("RiderInvites").doc(inviteId);
  }

  return db.runTransaction(async (tx) => {
    const [inviteSnap, userSnap] = await tx.getAll(ref, db.collection("Users").doc(riderId));
    const user = userSnap.data();
    if (!isRider(user)) {
      throw new HttpsError("permission-denied", "Only rider accounts can answer an invitation.");
    }
    if (isSuspended(user)) {
      throw new HttpsError("permission-denied", "Your rider account is suspended.");
    }
    const invite = inviteSnap.data();
    if (!invite || invite.status !== "pending" || invite.expiresAt.toMillis() <= Date.now()) {
      throw notFound();
    }
    const token = request.auth.token;
    const sentToThem = token.email_verified === true && !!invite.email &&
      invite.email === String(token.email || "").toLowerCase();
    if (!code && !sentToThem) throw notFound();

    if (!accept) {
      tx.update(ref, { status: "declined" });
      return { shopId: invite.shopId, shopName: invite.shopName, accepted: false };
    }
    tx.set(db.collection("ShopRiders").doc(shopRiderId(invite.shopId, riderId)), {
      shopId: invite.shopId,
      shopName: invite.shopName,
      riderId,
      riderName: user.fullname || user.name || invite.name || "Rider",
      riderPhone: user.phone || "",
      riderPhotoUrl: user.photoUrl || null,
      invitedBy: invite.invitedBy,
      joinedAt: FieldValue.serverTimestamp(),
    });
    tx.delete(ref);
    return { shopId: invite.shopId, shopName: invite.shopName, accepted: true };
  });
});

exports.isRiderOfShop = isRiderOfShop;
exports.onlineShopRiders = onlineShopRiders;
