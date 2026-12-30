// Shop riders end to end on the emulators: invitations, joining, accepting
// orders. Run with: npm run test:functions
import assert from "node:assert/strict";
import { before, test } from "node:test";
import admin from "firebase-admin";

const PROJECT = "demo-local-bazaar-functions";
process.env.FIRESTORE_EMULATOR_HOST ??= "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= "127.0.0.1:9099";
admin.initializeApp({ projectId: PROJECT });
const db = admin.firestore();
const auth = admin.auth();

/** Creates a signed-in account and returns a function that calls callables as it. */
async function account(uid, profile, { emailVerified = false } = {}) {
  const email = `${uid}@example.com`;
  await auth.createUser({ uid, email, emailVerified, password: "demo1234" });
  if (profile) await db.collection("Users").doc(uid).set({ fullname: uid, email, ...profile });
  const res = await fetch(
    `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo`,
    { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ email, password: "demo1234", returnSecureToken: true }) });
  const { idToken } = await res.json();
  return (name, data) => call(name, data, idToken);
}

/** The function's result, or its error code. */
async function call(name, data, idToken) {
  const res = await fetch(`http://127.0.0.1:5001/${PROJECT}/us-central1/${name}`, {
    method: "POST",
    headers: { "content-type": "application/json", ...(idToken && { authorization: `Bearer ${idToken}` }) },
    body: JSON.stringify({ data }),
  });
  const body = await res.json();
  return body.error ? body.error.status : body.result;
}

const order = (id, shopId, extra = {}) =>
  db.collection("OnlineOrders").doc(id).set({ shopId, status: "ready_for_pickup", riderId: null, ...extra });
const member = (shopId, uid) => db.collection("ShopRiders").doc(`${shopId}_${uid}`).get();

let ownerA, ownerB, ravi, sita, approved, suspended, customer;

before(async () => {
  await db.collection("Shops").doc("shopA").set({ name: "Fresh Mart", shopAdmin: "ownerA", latitude: "26.9", longitude: "75.7" });
  await db.collection("Shops").doc("shopB").set({ name: "Other", shopAdmin: "ownerB", latitude: "26.9", longitude: "75.7" });
  [ownerA, ownerB, ravi, sita, approved, suspended, customer] = await Promise.all([
    account("ownerA", { userType: "SHOP_ADMIN" }),
    account("ownerB", { userType: "SHOP_ADMIN" }),
    account("ravi", { userType: "RIDER", phone: "111" }, { emailVerified: true }),
    account("sita", { userType: "RIDER" }),
    account("approved", { userType: "RIDER", riderApproved: true }),
    account("suspended", { userType: "RIDER", riderApproved: false }),
    account("customer", {}),
  ]);
});

test("only a shop's admin can invite for it", async () => {
  const invite = { shopId: "shopA", email: "x@example.com" };
  assert.equal(await call("inviteShopRider", invite), "UNAUTHENTICATED");
  assert.equal(await ownerB("inviteShopRider", invite), "PERMISSION_DENIED");
  assert.equal(await ravi("inviteShopRider", invite), "PERMISSION_DENIED");
  assert.equal(await ownerA("inviteShopRider", { shopId: "missing", email: "x@example.com" }), "PERMISSION_DENIED");
  assert.equal(await ownerA("inviteShopRider", { shopId: "shopA" }), "INVALID_ARGUMENT");
  assert.equal(await ownerA("inviteShopRider", { shopId: "shopA", email: "nope" }), "INVALID_ARGUMENT");
});

test("a code adds one rider, once, for that shop's orders only", async () => {
  await order("a1", "shopA");
  await order("b1", "shopB");
  assert.equal(await sita("acceptDelivery", { orderId: "a1" }), "PERMISSION_DENIED");

  const { code, inviteId } = await ownerA("inviteShopRider", { shopId: "shopA", name: "Sita", phone: "98290 41234" });
  assert.match(code, /^[A-Z2-9]{8}$/);
  // Asking again for the same person gives the same invitation.
  assert.deepEqual(await ownerA("inviteShopRider", { shopId: "shopA", phone: "98290 41234" }), { code, inviteId });

  assert.equal(await sita("respondToShopInvite", { code: "WRONG234" }), "NOT_FOUND");
  assert.equal(await sita("respondToShopInvite", { inviteId }), "NOT_FOUND"); // the id alone proves nothing
  assert.equal(await customer("respondToShopInvite", { code }), "PERMISSION_DENIED");
  assert.equal(await suspended("respondToShopInvite", { code }), "PERMISSION_DENIED");

  const typed = `${code.slice(0, 4)}-${code.slice(4)}`.toLowerCase();
  assert.deepEqual(await sita("respondToShopInvite", { code: typed }), { shopId: "shopA", shopName: "Fresh Mart", accepted: true });
  assert.equal(await ravi("respondToShopInvite", { code }), "NOT_FOUND");
  assert.equal((await member("shopA", "sita")).data().riderName, "sita");
  assert.equal((await db.collection("Users").doc("sita").get()).data().riderApproved, undefined);

  assert.equal(await sita("acceptDelivery", { orderId: "b1" }), "PERMISSION_DENIED");
  assert.equal(await sita("acceptDelivery", { orderId: "missing" }), "PERMISSION_DENIED");
  assert.equal((await sita("acceptDelivery", { orderId: "a1" })).ok, true);
  const taken = (await db.collection("OnlineOrders").doc("a1").get()).data();
  assert.equal(taken.riderId, "sita");
  assert.equal(taken.status, "rider_assigned");
});

test("a removed or suspended rider can't take the shop's orders", async () => {
  await order("a2", "shopA");
  await db.collection("Users").doc("sita").update({ riderApproved: false });
  assert.equal(await sita("acceptDelivery", { orderId: "a2" }), "PERMISSION_DENIED");
  await db.collection("Users").doc("sita").update({ riderApproved: admin.firestore.FieldValue.delete() });
  await (await member("shopA", "sita")).ref.delete();
  assert.equal(await sita("acceptDelivery", { orderId: "a2" }), "PERMISSION_DENIED");
});

test("a confirmed email address can accept or decline without the code", async () => {
  const first = await ownerA("inviteShopRider", { shopId: "shopA", email: "Ravi@Example.com" });
  assert.equal((await ravi("respondToShopInvite", { inviteId: first.inviteId, accept: false })).accepted, false);
  assert.equal(await ravi("respondToShopInvite", { inviteId: first.inviteId }), "NOT_FOUND");
  assert.equal((await member("shopA", "ravi")).exists, false);

  const again = await ownerA("inviteShopRider", { shopId: "shopA", email: "ravi@example.com" });
  assert.notEqual(again.inviteId, first.inviteId);
  assert.equal((await ravi("respondToShopInvite", { inviteId: again.inviteId })).accepted, true);

  // Same address typed at sign-up but never confirmed: not enough.
  const unconfirmed = await ownerA("inviteShopRider", { shopId: "shopA", email: "sita@example.com" });
  assert.equal(await sita("respondToShopInvite", { inviteId: unconfirmed.inviteId }), "NOT_FOUND");
});

test("expired invitations and too many open ones are refused", async () => {
  const { inviteId, code } = await ownerB("inviteShopRider", { shopId: "shopB", email: "late@example.com" });
  await db.collection("RiderInvites").doc(inviteId).update({ expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() - 1000) });
  assert.equal(await sita("respondToShopInvite", { code }), "NOT_FOUND");
  for (let i = 0; i < 25; i++) {
    assert.ok((await ownerB("inviteShopRider", { shopId: "shopB", email: `p${i}@example.com` })).code);
  }
  assert.equal(await ownerB("inviteShopRider", { shopId: "shopB", email: "one-more@example.com" }), "RESOURCE_EXHAUSTED");
});

test("marketplace riders still need approval, location and the radius", async () => {
  await order("b2", "shopB");
  assert.equal(await ravi("acceptDelivery", { orderId: "b2" }), "PERMISSION_DENIED");
  assert.equal(await approved("acceptDelivery", { orderId: "b2" }), "FAILED_PRECONDITION");
  const place = (latitude) => db.collection("Riders").doc("approved").set({ location: { latitude, longitude: 75.7 } });
  await place(20);
  assert.equal(await approved("acceptDelivery", { orderId: "b2" }), "FAILED_PRECONDITION");
  await place(26.91);
  assert.ok((await approved("acceptDelivery", { orderId: "b2" })).distanceKm < 5);
  assert.equal(await approved("acceptDelivery", { orderId: "b2" }), "FAILED_PRECONDITION"); // taken
  assert.equal(await approved("acceptDelivery", { orderId: "missing" }), "NOT_FOUND");
});
