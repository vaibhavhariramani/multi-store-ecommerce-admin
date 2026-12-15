/**
 * Online payments (Razorpay) for the Local Bazaar client app checkout.
 *
 * Flow:
 *   1. Client calls `createRazorpayOrder` with the cart (product ids +
 *      quantities) and delivery details. This function re-prices every line
 *      from `Products` (the client's prices are never trusted), creates a
 *      Razorpay order for the total, and stores everything in a
 *      `PaymentCheckouts/{checkoutId}` doc. No `OnlineOrders` doc exists yet,
 *      so merchants, riders and the customer's order list never see an
 *      unpaid order.
 *   2. Client opens Razorpay Checkout with the returned order id.
 *   3. On success the client calls `verifyRazorpayPayment` with Razorpay's
 *      signature. The signature is checked with the key secret and the
 *      payment is re-fetched from Razorpay to confirm amount + status, then
 *      the real `OnlineOrders` + `Items` docs are written (one order per
 *      shop, same shape CartController.placeOrder writes for COD).
 *   4. `razorpayWebhook` does the same as step 3 from Razorpay's side, so an
 *      order still gets created if the app is killed right after paying.
 *      Both paths run in a transaction on the checkout doc, so the orders
 *      are only ever written once.
 *
 * Secrets (set once with `firebase functions:secrets:set <NAME>`):
 *   RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET, RAZORPAY_WEBHOOK_SECRET
 */
const crypto = require("crypto");
const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { defineSecret } = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");

const RAZORPAY_KEY_ID = defineSecret("RAZORPAY_KEY_ID");
const RAZORPAY_KEY_SECRET = defineSecret("RAZORPAY_KEY_SECRET");
const RAZORPAY_WEBHOOK_SECRET = defineSecret("RAZORPAY_WEBHOOK_SECRET");

const RAZORPAY_API = "https://api.razorpay.com/v1";
const MAX_LINES = 100;
const MAX_QTY_PER_LINE = 99;
// Razorpay's minimum order amount is ₹1 (100 paise).
const MIN_AMOUNT_PAISE = 100;
// Unpaid checkouts older than this are marked expired by the cleanup job.
const CHECKOUT_TTL_MS = 2 * 60 * 60 * 1000;

// Products in this app store `currencyType` as a code ("INR", "AED", ...).
// GUESS: an empty value is treated as INR, since the platform is India-first.
function isInr(currencyType) {
  const c = (currencyType || "").toString().trim().toUpperCase();
  return c === "" || c === "INR" || c === "₹" || c === "RS";
}

function razorpayAuthHeader() {
  const raw = `${RAZORPAY_KEY_ID.value()}:${RAZORPAY_KEY_SECRET.value()}`;
  return "Basic " + Buffer.from(raw).toString("base64");
}

async function razorpayRequest(method, path, body) {
  const res = await fetch(`${RAZORPAY_API}${path}`, {
    method,
    headers: {
      Authorization: razorpayAuthHeader(),
      "Content-Type": "application/json",
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) {
    logger.error("Razorpay API error", { path, status: res.status, error: json.error });
    throw new HttpsError("unavailable", "Payment provider error. Please try again.");
  }
  return json;
}

function safeEqualHex(a, b) {
  const ba = Buffer.from(String(a), "utf8");
  const bb = Buffer.from(String(b), "utf8");
  return ba.length === bb.length && crypto.timingSafeEqual(ba, bb);
}

function hmacHex(secret, payload) {
  return crypto.createHmac("sha256", secret).update(payload).digest("hex");
}

// Products are keyed by barcode in this project (the client's
// CartItem.productId is `product.id ?? product.barcode`). GUESS: fall back
// to a barcode query in case some docs use auto ids.
async function loadProduct(db, productId, shopId) {
  const direct = await db.collection("Products").doc(productId).get();
  if (direct.exists) return direct.data();
  const barcodes = [productId, Number(productId)].filter((v) => v === v); // drop NaN
  const snap = await db.collection("Products").where("barcode", "in", barcodes).limit(10).get();
  const match = snap.docs.find((d) => !shopId || d.data().shopId === shopId);
  return match ? match.data() : null;
}

/**
 * Re-prices the cart server-side. Returns the per-shop breakdown that will
 * later become OnlineOrders docs, plus the grand total in paise.
 */
async function priceCart(db, rawItems) {
  if (!Array.isArray(rawItems) || rawItems.length === 0 || rawItems.length > MAX_LINES) {
    throw new HttpsError("invalid-argument", "Your cart is empty or too large.");
  }
  const shops = {};
  let totalPaise = 0;
  for (const raw of rawItems) {
    const productId = raw && typeof raw.productId === "string" ? raw.productId.trim() : "";
    const quantity = Number(raw && raw.quantity);
    if (!productId || !Number.isInteger(quantity) || quantity < 1 || quantity > MAX_QTY_PER_LINE) {
      throw new HttpsError("invalid-argument", "Invalid cart item.");
    }
    const product = await loadProduct(db, productId, raw.shopId || null);
    if (!product || product.isPublished === false) {
      throw new HttpsError("failed-precondition", "An item in your cart is no longer available.");
    }
    if (!isInr(product.currencyType)) {
      throw new HttpsError("failed-precondition", "Online payment is only available for INR prices.");
    }
    // Same rule as the client's CartItem.unitPrice: `discount` holds the
    // discounted selling price when present.
    const unitPrice = typeof product.discount === "number" ? product.discount : Number(product.price);
    if (!(unitPrice > 0)) {
      throw new HttpsError("failed-precondition", `${product.name || "An item"} has no valid price.`);
    }
    const unitPaise = Math.round(unitPrice * 100);
    const linePaise = unitPaise * quantity;
    const shopId = product.shopId || raw.shopId || "unknown";
    if (!shops[shopId]) shops[shopId] = { shopId, items: [], subtotalPaise: 0 };
    shops[shopId].items.push({
      productId,
      name: product.name || "",
      image: typeof product.image === "string" ? product.image : null,
      pieces: quantity,
      price: unitPaise / 100,
      total: linePaise / 100,
    });
    shops[shopId].subtotalPaise += linePaise;
    totalPaise += linePaise;
  }
  if (totalPaise < MIN_AMOUNT_PAISE) {
    throw new HttpsError("failed-precondition", "Order total is below the minimum for online payment.");
  }
  return { shops: Object.values(shops), totalPaise };
}

function cleanDelivery(d) {
  const str = (v, max) => (typeof v === "string" ? v.trim().slice(0, max) : "");
  const num = (v) => (typeof v === "number" && Number.isFinite(v) ? v : null);
  const delivery = {
    name: str(d && d.name, 120),
    phone: str(d && d.phone, 20),
    address: str(d && d.address, 500),
    latitude: num(d && d.latitude),
    longitude: num(d && d.longitude),
  };
  if (!delivery.phone || !delivery.address) {
    throw new HttpsError("invalid-argument", "A delivery address and phone number are required.");
  }
  return delivery;
}

exports.createRazorpayOrder = onCall(
  { secrets: [RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET] },
  async (request) => {
    if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required.");
    const uid = request.auth.uid;
    const db = admin.firestore();

    const delivery = cleanDelivery(request.data && request.data.delivery);
    const { shops, totalPaise } = await priceCart(db, request.data && request.data.items);

    const checkoutRef = db.collection("PaymentCheckouts").doc();
    const rzpOrder = await razorpayRequest("POST", "/orders", {
      amount: totalPaise,
      currency: "INR",
      receipt: checkoutRef.id,
      notes: { checkoutId: checkoutRef.id, customerUid: uid },
    });

    await checkoutRef.set({
      id: checkoutRef.id,
      customerUid: uid,
      status: "created",
      provider: "razorpay",
      razorpayOrderId: rzpOrder.id,
      amountPaise: totalPaise,
      currency: "INR",
      delivery,
      shops,
      orderIds: [],
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      checkoutId: checkoutRef.id,
      razorpayOrderId: rzpOrder.id,
      amount: totalPaise,
      currency: "INR",
      keyId: RAZORPAY_KEY_ID.value(),
    };
  }
);

/**
 * Turns a paid checkout into real OnlineOrders + Items docs. Idempotent:
 * whichever of the client verify call / webhook gets here first writes the
 * orders, the other one just returns the existing order ids.
 */
async function fulfillCheckout(db, checkoutRef, payment) {
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(checkoutRef);
    if (!snap.exists) throw new HttpsError("not-found", "Checkout not found.");
    const checkout = snap.data();
    if (checkout.status === "paid") return checkout.orderIds || [];

    // Merchant uid per shop, same best-effort lookup as the COD path.
    const merchantIds = {};
    for (const shop of checkout.shops) {
      if (shop.shopId === "unknown") continue;
      const shopSnap = await tx.get(db.collection("Shops").doc(shop.shopId));
      merchantIds[shop.shopId] = shopSnap.exists ? shopSnap.data().shopAdmin || null : null;
    }

    const now = admin.firestore.FieldValue.serverTimestamp();
    const orderIds = [];
    for (const shop of checkout.shops) {
      const orderRef = db.collection("OnlineOrders").doc();
      orderIds.push(orderRef.id);
      tx.set(orderRef, {
        id: orderRef.id,
        cartId: orderRef.id,
        checkoutId: checkoutRef.id,
        shopId: shop.shopId,
        merchantId: merchantIds[shop.shopId] || null,
        customerUid: checkout.customerUid,
        name: checkout.delivery.name,
        phone: checkout.delivery.phone,
        address: checkout.delivery.address,
        latitude: checkout.delivery.latitude,
        longitude: checkout.delivery.longitude,
        pincode: "",
        total: shop.subtotalPaise / 100,
        currencyType: "INR",
        status: "placed",
        paymentMethod: "ONLINE",
        paymentStatus: "paid",
        paymentProvider: "razorpay",
        razorpayOrderId: checkout.razorpayOrderId,
        razorpayPaymentId: payment.id,
        paidAt: now,
        deliveryMethod: "delivery",
        deliveryCharges: "0",
        DateOfDelivery: null,
        riderId: null,
        riderName: null,
        riderPhone: null,
        dateOfOrder: now,
        booking: now,
      });
      for (const item of shop.items) {
        const itemRef = db.collection("Items").doc();
        tx.set(itemRef, {
          orderID: orderRef.id,
          productId: item.productId,
          name: item.name,
          image: item.image,
          description: item.name,
          pieces: item.pieces,
          price: item.price,
          total: item.total,
        });
      }
    }

    tx.update(checkoutRef, {
      status: "paid",
      razorpayPaymentId: payment.id,
      paymentMethodUsed: payment.method || null,
      orderIds,
      paidAt: now,
    });
    return orderIds;
  });
}

/** Confirms with Razorpay that the payment really is for this order and amount. */
async function confirmPayment(paymentId, checkout) {
  const payment = await razorpayRequest("GET", `/payments/${encodeURIComponent(paymentId)}`);
  const ok =
    payment.order_id === checkout.razorpayOrderId &&
    Number(payment.amount) === Number(checkout.amountPaise) &&
    payment.currency === checkout.currency &&
    // GUESS: auto-capture is on in the Razorpay dashboard. "authorized" is
    // accepted too so a manual-capture account still works, but those
    // payments must then be captured from the dashboard.
    (payment.status === "captured" || payment.status === "authorized");
  if (!ok) {
    logger.warn("Payment did not match checkout", { paymentId, checkoutId: checkout.id, status: payment.status });
    throw new HttpsError("failed-precondition", "Payment could not be confirmed.");
  }
  return payment;
}

exports.verifyRazorpayPayment = onCall(
  { secrets: [RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET] },
  async (request) => {
    if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required.");
    const { checkoutId, razorpayOrderId, razorpayPaymentId, razorpaySignature } = request.data || {};
    for (const v of [checkoutId, razorpayOrderId, razorpayPaymentId, razorpaySignature]) {
      if (typeof v !== "string" || v.length === 0 || v.length > 200) {
        throw new HttpsError("invalid-argument", "Missing payment details.");
      }
    }

    const db = admin.firestore();
    const checkoutRef = db.collection("PaymentCheckouts").doc(checkoutId);
    const snap = await checkoutRef.get();
    if (!snap.exists || snap.data().customerUid !== request.auth.uid) {
      throw new HttpsError("not-found", "Checkout not found.");
    }
    const checkout = snap.data();
    if (checkout.status === "paid") return { orderIds: checkout.orderIds || [] };
    if (checkout.razorpayOrderId !== razorpayOrderId) {
      throw new HttpsError("invalid-argument", "Payment does not belong to this checkout.");
    }

    const expected = hmacHex(RAZORPAY_KEY_SECRET.value(), `${razorpayOrderId}|${razorpayPaymentId}`);
    if (!safeEqualHex(expected, razorpaySignature)) {
      throw new HttpsError("permission-denied", "Payment signature is invalid.");
    }

    const payment = await confirmPayment(razorpayPaymentId, checkout);
    const orderIds = await fulfillCheckout(db, checkoutRef, payment);
    return { orderIds };
  }
);

/**
 * Razorpay webhook (Dashboard > Settings > Webhooks). Subscribe to
 * `payment.captured` and `order.paid`, with RAZORPAY_WEBHOOK_SECRET as the
 * secret. Safety net for when the app never calls verifyRazorpayPayment.
 */
exports.razorpayWebhook = onRequest(
  { secrets: [RAZORPAY_WEBHOOK_SECRET] },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).send("Method not allowed");
      return;
    }
    const signature = req.get("X-Razorpay-Signature") || "";
    const expected = hmacHex(RAZORPAY_WEBHOOK_SECRET.value(), req.rawBody);
    if (!signature || !safeEqualHex(expected, signature)) {
      res.status(401).send("Invalid signature");
      return;
    }

    const event = req.body || {};
    try {
      if (event.event === "payment.captured" || event.event === "order.paid") {
        const payment = event.payload && event.payload.payment && event.payload.payment.entity;
        if (!payment || !payment.order_id) {
          res.status(200).send("ignored");
          return;
        }
        const db = admin.firestore();
        const found = await db
          .collection("PaymentCheckouts")
          .where("razorpayOrderId", "==", payment.order_id)
          .limit(1)
          .get();
        if (found.empty) {
          logger.warn("Webhook for unknown Razorpay order", { orderId: payment.order_id });
          res.status(200).send("unknown order");
          return;
        }
        const checkout = found.docs[0].data();
        if (checkout.status !== "paid") {
          if (Number(payment.amount) !== Number(checkout.amountPaise) || payment.currency !== checkout.currency) {
            logger.error("Webhook amount mismatch", { checkoutId: checkout.id, paymentId: payment.id });
            res.status(200).send("amount mismatch");
            return;
          }
          await fulfillCheckout(db, found.docs[0].ref, payment);
        }
      } else if (event.event === "payment.failed") {
        const payment = event.payload && event.payload.payment && event.payload.payment.entity;
        logger.info("Razorpay payment failed", {
          orderId: payment && payment.order_id,
          reason: payment && payment.error_description,
        });
      }
      res.status(200).send("ok");
    } catch (e) {
      logger.error("Webhook handling failed", e);
      // Non-2xx makes Razorpay retry later.
      res.status(500).send("error");
    }
  }
);

/** Marks abandoned (never paid) checkouts as expired. Nothing else to undo. */
exports.expireUnpaidCheckouts = onSchedule("every 60 minutes", async () => {
  const db = admin.firestore();
  const cutoff = Date.now() - CHECKOUT_TTL_MS;
  const snap = await db.collection("PaymentCheckouts").where("status", "==", "created").limit(500).get();
  const batch = db.batch();
  let n = 0;
  for (const doc of snap.docs) {
    const createdAt = doc.data().createdAt;
    if (createdAt && createdAt.toMillis() < cutoff) {
      batch.update(doc.ref, { status: "expired" });
      n++;
    }
  }
  if (n > 0) await batch.commit();
  logger.info(`Expired ${n} unpaid checkouts`);
});
