// Firestore security rules tests. Run with:
//   npm run test:rules
// (starts the Firestore emulator, runs this file with node:test, stops it).
import { readFileSync } from "node:fs";
import { after, before, beforeEach, describe, test } from "node:test";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  limit,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from "firebase/firestore";

const PROJECT_ID = "demo-local-bazaar-rules";

let env;

const users = {
  admin: { userType: "ADMIN" },
  merchant: { userType: "MERCHANT" },
  affiliate: { userType: "AFFILIATES" },
  ownerA: { userType: "SHOP_ADMIN" },
  ownerB: { userType: "SHOP_ADMIN" },
  coAdminA: { userType: "SHOP_ADMIN" },
  rider: { userType: "RIDER" },
  approvedRider: { userType: "RIDER", riderApproved: true },
  customer: { fullName: "Cara Customer" },
  stranger: { fullName: "Sam Stranger" },
};

function as(uid, email) {
  return env.authenticatedContext(uid, { email: email ?? `${uid}@example.com` }).firestore();
}
const anon = () => env.unauthenticatedContext().firestore();

/** The fields of an order that the rules look at, as the Client app writes them. */
const newOrder = (extra = {}) => ({
  shopId: "shopA", customerUid: "customer", status: "placed", riderId: null,
  paymentMethod: "COD", paymentStatus: "pending", total: 10, ...extra,
});
const newItem = (orderID, extra = {}) => ({ orderID, name: "Apple", productId: "pA", pieces: 1, price: 10, total: 10, ...extra });

before(async () => {
  env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: readFileSync(process.env.FIRESTORE_RULES || new URL("../../firestore.rules", import.meta.url), "utf8") },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const [uid, data] of Object.entries(users)) {
      await setDoc(doc(db, "Users", uid), { id: uid, ...data });
    }
    await setDoc(doc(db, "Shops", "shopA"), { name: "A", shopAdmin: "ownerA", additionalAdmins: ["coAdminA"], isactive: true });
    await setDoc(doc(db, "Shops", "shopB"), { name: "B", shopAdmin: "ownerB", isactive: true });
    await setDoc(doc(db, "Shops", "shopR"), { name: "R", shopAdmin: "ownerB", isactive: false, restricted: true });
    await setDoc(doc(db, "Products", "pA"), { shopId: "shopA", name: "Apple", price: 10 });
    await setDoc(doc(db, "Products", "pB"), { shopId: "shopB", name: "Bread", price: 20 });
    await setDoc(doc(db, "Bills", "bA"), { shopId: "shopA", total: 10 });
    await setDoc(doc(db, "Bills", "bB"), { shopId: "shopB", total: 20 });
    await setDoc(doc(db, "OnlineOrders", "oA"), { shopId: "shopA", customerUid: "customer", status: "placed", riderId: "rider", booking: 1 });
    await setDoc(doc(db, "OnlineOrders", "oB"), { shopId: "shopB", customerUid: "customer", status: "placed", riderId: null, booking: 2 });
    await setDoc(doc(db, "Items", "iA"), { orderID: "oA", name: "Apple" });
    await setDoc(doc(db, "Items", "iB"), { orderID: "oB", name: "Bread" });
    await setDoc(doc(db, "Notifications", "nAll"), { targetType: "all", createdBy: "admin", createdOn: 3 });
    await setDoc(doc(db, "Notifications", "nShopA"), { targetType: "shop", targetShopId: "shopA", createdBy: "ownerA", createdOn: 2 });
    await setDoc(doc(db, "Notifications", "nAlertB"), { targetType: "shop_admin_alert", targetUserId: "ownerB", createdBy: "admin", createdOn: 1 });
    await setDoc(doc(db, "Employee", "e1"), { name: "Delivery Dan" });
    await setDoc(doc(db, "InvitedUsers", "inv1"), { email: "x@example.com", userType: "ADMIN" });
  });
});

describe("role is not client-writable", () => {
  test("new user can sign up as customer, shop admin or rider", async () => {
    await assertSucceeds(setDoc(doc(as("n1"), "Users", "n1"), { fullName: "N" }));
    await assertSucceeds(setDoc(doc(as("n2"), "Users", "n2"), { userType: "SHOP_ADMIN" }));
    await assertSucceeds(setDoc(doc(as("n3"), "Users", "n3"), { userType: "RIDER" }));
  });

  test("new user cannot sign up with an elevated role or explicit permissions", async () => {
    for (const role of ["ADMIN", "SUPERADMIN", "MERCHANT", "COUNTRY_HEAD", "AFFILIATES"]) {
      await assertFails(setDoc(doc(as("n4"), "Users", "n4"), { userType: role }));
    }
    await assertFails(setDoc(doc(as("n5"), "Users", "n5"), { userType: "SHOP_ADMIN", permissions: ["platform.full_access"] }));
  });

  test("shop admin cannot promote themselves or grant themselves permissions", async () => {
    await assertFails(updateDoc(doc(as("ownerA"), "Users", "ownerA"), { userType: "ADMIN" }));
    await assertFails(updateDoc(doc(as("ownerA"), "Users", "ownerA"), { permissions: ["platform.full_access"] }));
    await assertSucceeds(updateDoc(doc(as("ownerA"), "Users", "ownerA"), { fullname: "Owner A" }));
  });

  test("shop admin cannot write anyone else's Users doc", async () => {
    await assertFails(updateDoc(doc(as("ownerA"), "Users", "ownerB"), { userType: "ADMIN" }));
    await assertFails(setDoc(doc(as("ownerA"), "Users", "fresh"), { userType: "ADMIN" }));
  });

  test("regional manager cannot grant roles", async () => {
    await assertFails(updateDoc(doc(as("merchant"), "Users", "ownerA"), { userType: "ADMIN" }));
  });

  test("customer may onboard as a rider (delivery app), rider cannot jump roles", async () => {
    await assertSucceeds(setDoc(doc(as("customer"), "Users", "customer"), { userType: "RIDER" }, { merge: true }));
    await assertFails(updateDoc(doc(as("rider"), "Users", "rider"), { userType: "SHOP_ADMIN" }));
  });

  test("only a platform admin can approve a rider", async () => {
    await assertFails(setDoc(doc(as("n6"), "Users", "n6"), { userType: "RIDER", riderApproved: true }));
    await assertFails(updateDoc(doc(as("rider"), "Users", "rider"), { riderApproved: true }));
    await assertFails(updateDoc(doc(as("ownerA"), "Users", "rider"), { riderApproved: true }));
    await assertFails(updateDoc(doc(as("merchant"), "Users", "rider"), { riderApproved: true }));
    await assertSucceeds(updateDoc(doc(as("admin"), "Users", "rider"), { riderApproved: true }));
    await assertSucceeds(updateDoc(doc(as("rider"), "Users", "rider"), { fullname: "Ravi" }));
  });

  test("platform admin can grant roles", async () => {
    await assertSucceeds(updateDoc(doc(as("admin"), "Users", "ownerA"), { userType: "MERCHANT" }));
  });

  test("users can delete their own profile, and nobody else's", async () => {
    await assertSucceeds(deleteDoc(doc(as("customer"), "Users", "customer")));
    await assertSucceeds(deleteDoc(doc(as("ownerA"), "Users", "ownerA")));
    await assertFails(deleteDoc(doc(as("ownerB"), "Users", "rider")));
    await assertFails(deleteDoc(doc(as("merchant"), "Users", "ownerB")));
  });
});

describe("user directory", () => {
  test("shop admin cannot list or read customers", async () => {
    await assertFails(getDocs(collection(as("ownerA"), "Users")));
    await assertFails(getDoc(doc(as("ownerA"), "Users", "customer")));
  });
  test("shop admin cannot browse rider profiles", async () => {
    await assertFails(getDoc(doc(as("ownerA"), "Users", "rider")));
    await assertFails(getDocs(query(collection(as("ownerA"), "Users"), where("userType", "==", "RIDER"))));
  });
  test("oversight roles can list users; everyone can read themselves", async () => {
    await assertSucceeds(getDocs(collection(as("admin"), "Users")));
    await assertSucceeds(getDocs(collection(as("affiliate"), "Users")));
    await assertSucceeds(getDoc(doc(as("customer"), "Users", "customer")));
  });
  test("favorites and addresses are private to the customer", async () => {
    await assertSucceeds(setDoc(doc(as("customer"), "Users", "customer", "Addresses", "a1"), { line1: "x" }));
    await assertFails(getDoc(doc(as("ownerA"), "Users", "customer", "Addresses", "a1")));
  });
});

describe("products are scoped to the owner's shop", () => {
  test("owner and co-admin can manage their own shop's products", async () => {
    await assertSucceeds(updateDoc(doc(as("ownerA"), "Products", "pA"), { price: 11 }));
    await assertSucceeds(updateDoc(doc(as("coAdminA"), "Products", "pA"), { price: 12 }));
    await assertSucceeds(setDoc(doc(as("ownerA"), "Products", "pA2"), { shopId: "shopA", name: "Pear" }));
    await assertSucceeds(deleteDoc(doc(as("ownerA"), "Products", "pA")));
  });
  test("owner cannot touch another shop's products", async () => {
    await assertFails(updateDoc(doc(as("ownerA"), "Products", "pB"), { price: 1 }));
    await assertFails(deleteDoc(doc(as("ownerA"), "Products", "pB")));
    await assertFails(setDoc(doc(as("ownerA"), "Products", "pX"), { shopId: "shopB", name: "Fake" }));
  });
  test("owner cannot move their product into another shop", async () => {
    await assertFails(updateDoc(doc(as("ownerA"), "Products", "pA"), { shopId: "shopB" }));
  });
  test("customers and guests can browse but not write", async () => {
    await assertSucceeds(getDoc(doc(anon(), "Products", "pB")));
    await assertFails(updateDoc(doc(as("customer"), "Products", "pB"), { price: 0 }));
  });
  test("regional manager can manage any shop's products", async () => {
    await assertSucceeds(updateDoc(doc(as("merchant"), "Products", "pB"), { price: 21 }));
  });
});

describe("shops", () => {
  test("owner edits branding but not ownership or moderation fields", async () => {
    await assertSucceeds(updateDoc(doc(as("ownerA"), "Shops", "shopA"), { name: "A+" }));
    await assertFails(updateDoc(doc(as("ownerA"), "Shops", "shopA"), { shopAdmin: "stranger" }));
    await assertFails(updateDoc(doc(as("ownerA"), "Shops", "shopA"), { restricted: false }));
  });
  test("owner cannot edit another shop", async () => {
    await assertFails(updateDoc(doc(as("ownerA"), "Shops", "shopB"), { name: "mine now" }));
  });
  test("restricted shop cannot switch itself back on", async () => {
    await assertFails(updateDoc(doc(as("ownerB"), "Shops", "shopR"), { isactive: true }));
  });
  test("self-service onboarding creates a shop the caller owns", async () => {
    await assertSucceeds(setDoc(doc(as("ownerA"), "Shops", "shopNew"), { shopAdmin: "ownerA", name: "New" }));
    await assertFails(setDoc(doc(as("ownerA"), "Shops", "shopNew2"), { shopAdmin: "ownerB", name: "New" }));
    await assertFails(setDoc(doc(as("customer"), "Shops", "shopNew3"), { shopAdmin: "customer", name: "New" }));
  });
  test("merchant can restrict a shop; shop admin cannot delete", async () => {
    await assertSucceeds(updateDoc(doc(as("merchant"), "Shops", "shopB"), { restricted: true, isactive: false }));
    await assertFails(deleteDoc(doc(as("ownerA"), "Shops", "shopA")));
  });
});

describe("orders, items and bills", () => {
  test("owner lists only their shop's orders", async () => {
    await assertSucceeds(getDocs(query(collection(as("ownerA"), "OnlineOrders"), where("shopId", "==", "shopA"))));
    await assertFails(getDocs(query(collection(as("ownerA"), "OnlineOrders"), where("shopId", "==", "shopB"))));
    await assertFails(getDocs(collection(as("ownerA"), "OnlineOrders")));
    await assertFails(getDoc(doc(as("ownerA"), "OnlineOrders", "oB")));
  });
  test("owner updates only their shop's orders", async () => {
    await assertSucceeds(updateDoc(doc(as("ownerA"), "OnlineOrders", "oA"), { status: "accepted" }));
    await assertFails(updateDoc(doc(as("ownerA"), "OnlineOrders", "oB"), { status: "cancelled" }));
    await assertFails(deleteDoc(doc(as("ownerA"), "OnlineOrders", "oB")));
  });
  test("customer places a clean order and reads their own", async () => {
    const db = as("customer");
    await assertSucceeds(setDoc(doc(db, "OnlineOrders", "oNew"), newOrder({ shopId: "shopA", customerUid: "customer", status: "placed", riderId: null })));
    await assertSucceeds(setDoc(doc(db, "Items", "iNew"), newItem("oNew")));
    await assertSucceeds(getDocs(query(collection(db, "OnlineOrders"), where("customerUid", "==", "customer"))));
  });
  test("customer cannot pre-set status or rider, or order for someone else", async () => {
    const db = as("customer");
    await assertFails(setDoc(doc(db, "OnlineOrders", "o1"), newOrder({ shopId: "shopA", customerUid: "customer", status: "delivered", riderId: null })));
    await assertFails(setDoc(doc(db, "OnlineOrders", "o2"), newOrder({ shopId: "shopA", customerUid: "customer", status: "placed", riderId: "rider" })));
    await assertFails(setDoc(doc(db, "OnlineOrders", "o3"), newOrder({ shopId: "shopA", customerUid: "stranger", status: "placed", riderId: null })));
    await assertFails(setDoc(doc(db, "OnlineOrders", "o4"), newOrder({ shopId: "noSuchShop", customerUid: "customer", status: "placed", riderId: null })));
  });
  test("the app's checkout, which writes an order and its lines together, works", async () => {
    const db = as("customer");
    const batch = writeBatch(db);
    batch.set(doc(db, "OnlineOrders", "oBatch"), newOrder());
    for (let i = 0; i < 40; i++) batch.set(doc(collection(db, "Items")), newItem("oBatch"));
    await assertSucceeds(batch.commit());
  });
  test("customer cannot write a paid order, a negative total or the price check result", async () => {
    const db = as("customer");
    for (const extra of [
      { paymentStatus: "paid" },
      { paymentMethod: "ONLINE" },
      { total: -100 },
      { priceCheck: { ok: true } },
    ]) {
      await assertFails(setDoc(doc(db, "OnlineOrders", "oBad"), newOrder(extra)));
    }
  });
  test("lines can't be added to someone else's order, with silly quantities, or once the shop has started", async () => {
    await assertFails(setDoc(doc(as("stranger"), "Items", "x"), newItem("oB")));
    await assertFails(setDoc(doc(as("customer"), "Items", "x"), newItem("oB", { pieces: -5 })));
    await assertSucceeds(updateDoc(doc(as("ownerB"), "OnlineOrders", "oB"), { status: "confirmed" }));
    await assertFails(setDoc(doc(as("customer"), "Items", "x"), newItem("oB")));
  });
  test("a self-made shop admin cannot follow riders' live location", async () => {
    await env.withSecurityRulesDisabled((c) =>
      setDoc(doc(c.firestore(), "Riders", "rider"), { location: { latitude: 1, longitude: 1 }, isOnline: true }));
    await assertFails(getDoc(doc(as("ownerB"), "Riders", "rider")));
    await assertFails(getDocs(collection(as("ownerB"), "Riders")));
    await assertSucceeds(getDoc(doc(as("rider"), "Riders", "rider")));
    await assertSucceeds(getDoc(doc(as("admin"), "Riders", "rider")));
  });
  test("a rider can delete their profile and rider data together", async () => {
    await env.withSecurityRulesDisabled((c) => setDoc(doc(c.firestore(), "Riders", "rider"), { isOnline: true }));
    const db = as("rider");
    const batch = writeBatch(db);
    batch.delete(doc(db, "Riders", "rider"));
    batch.delete(doc(db, "Users", "rider"));
    await assertSucceeds(batch.commit());
  });
  test("stranger cannot read someone else's order", async () => {
    await assertFails(getDoc(doc(as("stranger"), "OnlineOrders", "oA")));
  });
  test("rider advances only their assigned order's status", async () => {
    await assertSucceeds(updateDoc(doc(as("rider"), "OnlineOrders", "oA"), { status: "picked_up" }));
    await assertFails(updateDoc(doc(as("rider"), "OnlineOrders", "oA"), { total: 0 }));
    await assertFails(updateDoc(doc(as("rider"), "OnlineOrders", "oB"), { status: "picked_up" }));
  });
  test("only approved riders see open jobs, and only while they wait for a rider", async () => {
    await env.withSecurityRulesDisabled((c) =>
      setDoc(doc(c.firestore(), "OnlineOrders", "oOpen"), { shopId: "shopA", customerUid: "customer", status: "ready_for_pickup", riderId: null }));
    const openJobs = (uid) => getDocs(query(collection(as(uid), "OnlineOrders"), where("status", "==", "ready_for_pickup"), limit(50)));
    await assertSucceeds(openJobs("approvedRider"));
    await assertFails(openJobs("rider"));
    await assertFails(openJobs("customer"));
    await assertFails(getDoc(doc(as("rider"), "OnlineOrders", "oOpen")));
    await assertFails(getDoc(doc(as("approvedRider"), "OnlineOrders", "oB")));
    await assertFails(updateDoc(doc(as("approvedRider"), "OnlineOrders", "oOpen"), { riderId: "approvedRider" }));
  });
  test("items follow their order's shop", async () => {
    await assertSucceeds(getDocs(query(collection(as("ownerA"), "Items"), where("orderID", "==", "oA"))));
    await assertFails(getDocs(query(collection(as("ownerA"), "Items"), where("orderID", "==", "oB"))));
    await assertSucceeds(getDocs(query(collection(as("customer"), "Items"), where("orderID", "==", "oB"))));
  });
  test("bills are scoped to their shop", async () => {
    await assertSucceeds(getDocs(query(collection(as("ownerA"), "Bills"), where("shopId", "==", "shopA"))));
    await assertFails(getDocs(query(collection(as("ownerA"), "Bills"), where("shopId", "==", "shopB"))));
    // Billing looks up the new bill's number before writing it.
    await assertSucceeds(getDoc(doc(as("ownerA"), "Bills", "bNew")));
    await assertSucceeds(getDoc(doc(as("ownerA"), "Bills", "bA")));
    await assertFails(getDoc(doc(as("ownerA"), "Bills", "bB")));
    await assertFails(getDoc(doc(as("customer"), "Bills", "bNew")));
    await assertSucceeds(setDoc(doc(as("ownerA"), "Bills", "bA2"), { shopId: "shopA", total: 5 }));
    await assertFails(setDoc(doc(as("ownerA"), "Bills", "bX"), { shopId: "shopB", total: 5 }));
    await assertFails(updateDoc(doc(as("ownerA"), "Bills", "bB"), { total: 0 }));
  });
});

describe("a shop's own riders", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (c) => {
      const db = c.firestore();
      await setDoc(doc(db, "Users", "suspended"), { userType: "RIDER", riderApproved: false });
      for (const [shop, uid] of [["shopA", "rider"], ["shopA", "suspended"], ["shopB", "approvedRider"]]) {
        await setDoc(doc(db, "ShopRiders", `${shop}_${uid}`), { shopId: shop, riderId: uid, riderName: uid });
      }
      await setDoc(doc(db, "OnlineOrders", "openA"), { shopId: "shopA", customerUid: "customer", status: "ready_for_pickup", riderId: null });
      await setDoc(doc(db, "OnlineOrders", "openB"), { shopId: "shopB", customerUid: "customer", status: "ready_for_pickup", riderId: null });
      await setDoc(doc(db, "RiderInvites", "i1"), { shopId: "shopA", email: "ravi@example.com", phone: "", code: "ABCD2345", status: "pending" });
    });
  });
  const openJobsOf = (uid, shop) =>
    getDocs(query(collection(as(uid), "OnlineOrders"), where("shopId", "==", shop), where("status", "==", "ready_for_pickup"), limit(50)));

  test("see that shop's open jobs, not another shop's or everyone's", async () => {
    await assertSucceeds(openJobsOf("rider", "shopA"));
    await assertSucceeds(getDoc(doc(as("rider"), "OnlineOrders", "openA")));
    await assertFails(openJobsOf("rider", "shopB"));
    await assertFails(getDoc(doc(as("rider"), "OnlineOrders", "openB")));
    await assertFails(getDocs(query(collection(as("rider"), "OnlineOrders"), where("status", "==", "ready_for_pickup"))));
    await assertFails(getDoc(doc(as("rider"), "OnlineOrders", "oB"))); // not ready yet
    await assertFails(updateDoc(doc(as("rider"), "OnlineOrders", "openA"), { riderId: "rider" }));
  });
  test("lose access when suspended, removed, or no longer a rider", async () => {
    await assertFails(openJobsOf("suspended", "shopA"));
    await assertSucceeds(deleteDoc(doc(as("ownerA"), "ShopRiders", "shopA_rider")));
    await assertFails(openJobsOf("rider", "shopA"));
    await env.withSecurityRulesDisabled((c) =>
      setDoc(doc(c.firestore(), "ShopRiders", "shopA_customer"), { shopId: "shopA", riderId: "customer" }));
    await assertFails(openJobsOf("customer", "shopA"));
  });
  test("nobody adds a rider from a client", async () => {
    for (const uid of ["ownerA", "rider", "stranger", "merchant"]) {
      await assertFails(setDoc(doc(as(uid), "ShopRiders", `shopA_${uid}`), { shopId: "shopA", riderId: uid }));
      await assertFails(setDoc(doc(as(uid), "RiderInvites", "iNew"), { shopId: "shopA", code: "X" }));
    }
    await assertFails(updateDoc(doc(as("ownerA"), "ShopRiders", "shopA_rider"), { riderName: "x" }));
    await assertFails(updateDoc(doc(as("ownerA"), "RiderInvites", "i1"), { shopId: "shopB" }));
  });
  test("are listed and removed only by their own shop, or themselves", async () => {
    const team = (uid, shop) => getDocs(query(collection(as(uid), "ShopRiders"), where("shopId", "==", shop)));
    await assertSucceeds(team("ownerA", "shopA"));
    await assertSucceeds(team("coAdminA", "shopA"));
    await assertFails(team("ownerA", "shopB"));
    await assertFails(team("customer", "shopA"));
    await assertFails(getDocs(collection(as("ownerA"), "ShopRiders")));
    await assertSucceeds(getDocs(query(collection(as("rider"), "ShopRiders"), where("riderId", "==", "rider"))));
    await assertFails(getDocs(query(collection(as("rider"), "ShopRiders"), where("riderId", "==", "approvedRider"))));
    await assertFails(deleteDoc(doc(as("ownerB"), "ShopRiders", "shopA_rider")));
    await assertSucceeds(deleteDoc(doc(as("rider"), "ShopRiders", "shopA_rider")));
  });
  test("are the only riders their shop can give an order to", async () => {
    const give = (uid, order, riderId) => updateDoc(doc(as(uid), "OnlineOrders", order), { riderId, status: "rider_assigned" });
    await assertSucceeds(give("ownerA", "openA", "rider"));
    await assertFails(give("ownerA", "openA", "approvedRider"));
    await assertFails(give("ownerA", "openA", "stranger"));
    await assertFails(give("ownerA", "openA", 5));
    await assertSucceeds(updateDoc(doc(as("ownerA"), "OnlineOrders", "openA"), { riderId: null, status: "ready_for_pickup" }));
    await assertSucceeds(give("merchant", "openA", "approvedRider"));
    // An order someone else already has can still move along.
    await assertSucceeds(updateDoc(doc(as("ownerA"), "OnlineOrders", "openA"), { status: "delivered" }));
  });
  test("invitations are seen by the shop and by their confirmed recipient", async () => {
    const inbox = (email, verified) =>
      getDocs(query(collection(env.authenticatedContext("n9", { email, email_verified: verified }).firestore(), "RiderInvites"),
        where("email", "==", "ravi@example.com"), where("status", "==", "pending")));
    await assertSucceeds(inbox("ravi@example.com", true));
    await assertFails(inbox("ravi@example.com", false));
    await assertFails(inbox("other@example.com", true));
    const invites = (uid) => getDocs(query(collection(as(uid), "RiderInvites"), where("shopId", "==", "shopA")));
    await assertSucceeds(invites("ownerA"));
    await assertFails(invites("ownerB"));
    await assertFails(invites("affiliate"));
    await assertFails(deleteDoc(doc(as("ownerB"), "RiderInvites", "i1")));
    await assertSucceeds(deleteDoc(doc(as("ownerA"), "RiderInvites", "i1")));
  });
});

describe("notifications and mail", () => {
  test("customers read customer-facing announcements with a filtered query", async () => {
    const q = query(collection(as("customer"), "Notifications"), where("targetType", "in", ["all", "shop"]), orderBy("createdOn", "desc"), limit(30));
    await assertSucceeds(getDocs(q));
    await assertFails(getDocs(query(collection(as("customer"), "Notifications"), orderBy("createdOn", "desc"))));
  });
  test("shop admin alerts are private to their target", async () => {
    await assertSucceeds(getDoc(doc(as("ownerB"), "Notifications", "nAlertB")));
    await assertFails(getDoc(doc(as("ownerA"), "Notifications", "nAlertB")));
  });
  test("shop admin sees their own sent history and notifies only their shop", async () => {
    await assertSucceeds(getDocs(query(collection(as("ownerA"), "Notifications"), where("createdBy", "==", "ownerA"), orderBy("createdOn", "desc"))));
    await assertSucceeds(setDoc(doc(as("ownerA"), "Notifications", "n1"), { targetType: "shop", targetShopId: "shopA", createdBy: "ownerA", createdOn: serverTimestamp() }));
    await assertFails(setDoc(doc(as("ownerA"), "Notifications", "n2"), { targetType: "shop", targetShopId: "shopB", createdBy: "ownerA" }));
    await assertFails(setDoc(doc(as("ownerA"), "Notifications", "n3"), { targetType: "all", createdBy: "ownerA" }));
  });
  test("shop admin can only mail themselves", async () => {
    await assertSucceeds(setDoc(doc(as("ownerA", "a@example.com"), "mail", "m1"), { to: ["a@example.com"], message: { subject: "hi" } }));
    await assertFails(setDoc(doc(as("ownerA", "a@example.com"), "mail", "m2"), { to: ["victim@example.com"], message: { subject: "phish" } }));
    await assertFails(setDoc(doc(as("customer"), "mail", "m3"), { to: ["customer@example.com"] }));
    await assertSucceeds(setDoc(doc(as("merchant"), "mail", "m4"), { to: ["anyone@example.com"] }));
  });
});

describe("admin internals", () => {
  test("shop admin cannot read invitations or other internal collections", async () => {
    await assertFails(getDoc(doc(as("ownerA"), "InvitedUsers", "inv1")));
    await assertFails(setDoc(doc(as("ownerA"), "InvitedUsers", "inv2"), { userType: "ADMIN" }));
    await assertFails(getDocs(collection(as("ownerA"), "OfflineOrders")));
    await assertSucceeds(getDocs(collection(as("merchant"), "OfflineOrders")));
  });
  test("manager catch-all does not reopen collections with their own rules", async () => {
    await assertFails(updateDoc(doc(as("merchant"), "Users", "ownerA"), { userType: "ADMIN" }));
    await assertFails(getDoc(doc(as("merchant"), "Users", "customer", "Addresses", "a1")));
  });
  test("activity log is append-only, as yourself", async () => {
    await assertSucceeds(setDoc(doc(as("ownerA"), "ActivityLogs", "l1"), { usersID: "ownerA", action: "x" }));
    await assertFails(setDoc(doc(as("ownerA"), "ActivityLogs", "l2"), { usersID: "ownerB", action: "x" }));
    await assertFails(updateDoc(doc(as("admin"), "ActivityLogs", "l1"), { action: "y" }));
  });
  test("rider picker roster readable by staff only", async () => {
    await assertSucceeds(getDocs(collection(as("ownerA"), "Employee")));
    await assertFails(getDocs(collection(as("customer"), "Employee")));
  });
  test("guests get nothing private", async () => {
    await assertFails(getDoc(doc(anon(), "Users", "customer")));
    await assertFails(getDoc(doc(anon(), "OnlineOrders", "oA")));
    await assertSucceeds(getDoc(doc(anon(), "Shops", "shopA")));
  });
});
