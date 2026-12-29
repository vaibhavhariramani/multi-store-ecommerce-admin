// File storage rules tests. Run together with the Firestore ones:
//   npm run test:rules
import { readFileSync } from "node:fs";
import { after, before, beforeEach, test } from "node:test";
import { assertFails, assertSucceeds, initializeTestEnvironment } from "@firebase/rules-unit-testing";
import { doc, setDoc } from "firebase/firestore";
import { deleteObject, getMetadata, listAll, ref, uploadBytes } from "firebase/storage";

const read = (env, file) => readFileSync(process.env[env] || new URL(`../../${file}`, import.meta.url), "utf8");
const bytes = new Uint8Array(4);
const jpg = { contentType: "image/jpeg" };
const pdf = { contentType: "application/pdf" };

let env;
before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-local-bazaar-rules",
    firestore: { rules: read("FIRESTORE_RULES", "firestore.rules") },
    storage: { rules: read("STORAGE_RULES", "storage.rules") },
  });
});
after(() => env?.cleanup());

const as = (uid) => env.authenticatedContext(uid).storage();
const anon = () => env.unauthenticatedContext().storage();

beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
  await env.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    for (const [uid, userType] of Object.entries({ admin: "ADMIN", ownerA: "SHOP_ADMIN", coAdminA: "SHOP_ADMIN", ownerB: "SHOP_ADMIN", customer: "CUSTOMER" })) {
      await setDoc(doc(db, "Users", uid), { userType });
    }
    await setDoc(doc(db, "Shops", "shopA"), { shopAdmin: "ownerA", additionalAdmins: ["coAdminA"] });
    await setDoc(doc(db, "Shops", "shopB"), { shopAdmin: "ownerB" });
    await uploadBytes(ref(c.storage(), "images/ProfileImages/product_1700000000000.png"), bytes, jpg);
    await uploadBytes(ref(c.storage(), "images/ProfileImages/customer.jpg"), bytes, jpg);
    await uploadBytes(ref(c.storage(), "invoices/shopA/INV-1.pdf"), bytes, pdf);
  });
});

test("strangers can't list, upload, replace or delete anything", async () => {
  const s = anon();
  await assertFails(listAll(ref(s, "/")));
  await assertFails(listAll(ref(s, "invoices/shopA")));
  await assertFails(uploadBytes(ref(s, "images/ProfileImages/x.jpg"), bytes, jpg));
  await assertFails(uploadBytes(ref(s, "anything.html"), bytes, { contentType: "text/html" }));
  await assertFails(deleteObject(ref(s, "images/ProfileImages/product_1700000000000.png")));
});
test("only the shop that made a bill, and managers, can open it", async () => {
  const bill = "invoices/shopA/INV-1.pdf";
  await assertFails(getMetadata(ref(anon(), bill)));
  for (const uid of ["customer", "ownerB", "nobody"]) await assertFails(getMetadata(ref(as(uid), bill)));
  for (const uid of ["ownerA", "coAdminA", "admin"]) await assertSucceeds(getMetadata(ref(as(uid), bill)));
});
test("a shop saves its own bills, not another shop's", async () => {
  await assertSucceeds(uploadBytes(ref(as("ownerA"), "invoices/shopA/INV-2.pdf"), bytes, pdf));
  await assertFails(uploadBytes(ref(as("ownerB"), "invoices/shopA/INV-1.pdf"), bytes, pdf));
  await assertFails(uploadBytes(ref(as("customer"), "invoices/shopA/INV-3.pdf"), bytes, pdf));
});
test("a signed-in user can't replace or delete other people's pictures", async () => {
  const s = as("ownerB");
  for (const name of ["product_1700000000000.png", "customer.jpg"]) {
    await assertFails(uploadBytes(ref(s, `images/ProfileImages/${name}`), bytes, jpg));
    await assertFails(deleteObject(ref(s, `images/ProfileImages/${name}`)));
  }
});
test("web pages and SVGs can't be uploaded as pictures", async () => {
  for (const contentType of ["text/html", "image/svg+xml"]) {
    await assertFails(uploadBytes(ref(as("customer"), "images/ProfileImages/x.png"), bytes, { contentType }));
  }
});
test("the apps' own uploads work, also from versions that don't name the type", async () => {
  await assertSucceeds(uploadBytes(ref(as("ownerA"), "images/ProfileImages/product_2.png"), bytes, { contentType: "application/octet-stream" }));
  await assertSucceeds(uploadBytes(ref(as("customer"), "images/ProfileImages/customer.jpg"), bytes, jpg));
  await assertSucceeds(getMetadata(ref(as("customer"), "images/ProfileImages/customer.jpg")));
});
