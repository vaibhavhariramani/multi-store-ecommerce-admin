/**
 * Connects one store's Local Bazaar orders to that store's own admin panel
 * (a separate Firebase project).
 *
 *  - storeOrdersMirror: pushes each new or changed order to the panel.
 *  - storeOrderApi: lets the panel list orders and move their status.
 *
 * Both directions are server to server and carry STORE_BRIDGE_SECRET, which
 * must hold the same value in both projects.
 */
const { onRequest } = require("firebase-functions/v2/https");
const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const { defineSecret } = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const crypto = require("crypto");
const { normalize, canMove } = require("./orderFlow");

admin.initializeApp();

const SECRET = defineSecret("STORE_BRIDGE_SECRET");

// the partner store.
const SHOP_ID = "YOUR_SHOP_ID";
const PANEL_WEBHOOK = "https://REGION-YOUR_STORE_PANEL_PROJECT.cloudfunctions.net/bazaarWebhook";

const db = () => admin.firestore();
const millis = (v) => (v && v.toMillis ? v.toMillis() : null);

async function itemsOf(orderId) {
  const snap = await db().collection("Items").where("orderID", "==", orderId).get();
  return snap.docs.map((d) => {
    const i = d.data();
    return {
      productId: String(i.productId || ""),
      name: i.name || "",
      image: i.image || "",
      pieces: Number(i.pieces) || 1,
      price: Number(i.price) || 0,
      total: Number(i.total) || 0,
    };
  });
}

async function describe(snap) {
  const o = snap.data();
  return {
    id: snap.id,
    version: snap.updateTime.toMillis(),
    status: normalize(o.status),
    name: o.name || "",
    phone: o.phone || "",
    address: o.address || "",
    latitude: o.latitude ?? null,
    longitude: o.longitude ?? null,
    total: Number(o.total) || 0,
    currency: o.currencyType || "",
    paymentMethod: o.paymentMethod || "",
    deliveryCharges: Number(o.deliveryCharges) || 0,
    riderName: o.riderName || "",
    riderPhone: o.riderPhone || "",
    cancelReason: o.cancelReason || "",
    placedAt: millis(o.dateOfOrder) || millis(o.booking) || snap.createTime.toMillis(),
    items: await itemsOf(snap.id),
  };
}

exports.storeOrdersMirror = onDocumentWritten(
  { document: "OnlineOrders/{orderId}", secrets: [SECRET], retry: false },
  async (event) => {
    const after = event.data.after;
    if (!after.exists || after.data().shopId !== SHOP_ID) return;
    // Read afresh so that events arriving out of order can't send old data.
    const ref = after.ref;
    let order = await describe(await ref.get());
    // Checkout writes the order first and its items just after.
    for (let attempt = 0; order.items.length === 0 && attempt < 5; attempt++) {
      await new Promise((resolve) => setTimeout(resolve, 1500));
      order = await describe(await ref.get());
    }
    const res = await fetch(PANEL_WEBHOOK, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-bridge-secret": SECRET.value().trim() },
      body: JSON.stringify({ order }),
    });
    if (!res.ok) logger.error("Store panel refused the order", { id: order.id, status: res.status });
  }
);

function authorised(req) {
  const given = Buffer.from(String(req.get("x-bridge-secret") || ""));
  const wanted = Buffer.from(SECRET.value().trim());
  return given.length === wanted.length && crypto.timingSafeEqual(given, wanted);
}

/**
 * POST {action: "list"} -> {orders}
 * POST {action: "status", orderId, status, reason?} -> {order}
 * POST {action: "stock", barcode, stock} -> {updated}
 */
exports.storeOrderApi = onRequest({ secrets: [SECRET] }, async (req, res) => {
  if (req.method !== "POST" || !authorised(req)) {
    res.status(401).json({ error: "Not authorised." });
    return;
  }
  const { action, orderId, status, reason } = req.body || {};
  try {
    if (action === "list") {
      const snap = await db().collection("OnlineOrders").where("shopId", "==", SHOP_ID).limit(200).get();
      res.json({ orders: await Promise.all(snap.docs.map(describe)) });
      return;
    }
    if (action === "stock") {
      const { barcode, stock } = req.body;
      if (typeof barcode !== "string" || !barcode || barcode.includes("/") || !Number.isInteger(stock)) {
        res.status(400).json({ error: "barcode and a whole-number stock are required." });
        return;
      }
      const product = db().collection("Products").doc(barcode);
      const found = await product.get();
      const ours = found.exists && found.data().shopId === SHOP_ID;
      // This app keeps stock as text in `quantity`.
      if (ours) await product.update({ quantity: String(Math.max(stock, 0)) });
      res.json({ updated: ours });
      return;
    }
    if (action !== "status" || typeof orderId !== "string" || !orderId || orderId.includes("/")) {
      res.status(400).json({ error: "Unknown request." });
      return;
    }
    const ref = db().collection("OnlineOrders").doc(orderId);
    const problem = await db().runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists || snap.data().shopId !== SHOP_ID) return "No such order for this store.";
      const from = normalize(snap.data().status);
      if (!canMove(from, status)) return `An order that is ${from} can't become ${status}.`;
      const now = admin.firestore.FieldValue.serverTimestamp();
      tx.update(ref, {
        status,
        statusUpdatedAt: now,
        ...(status === "cancelled" ? { cancelReason: String(reason || "").slice(0, 200) } : {}),
        ...(status === "picked_up" ? { pickedUpAt: now } : {}),
        ...(status === "delivered" ? { deliveredAt: now, DateOfDelivery: now } : {}),
      });
      return null;
    });
    if (problem) {
      res.status(409).json({ error: problem });
      return;
    }
    res.json({ order: await describe(await ref.get()) });
  } catch (e) {
    logger.error("storeOrderApi failed", e);
    res.status(500).json({ error: "Local Bazaar could not complete that." });
  }
});
