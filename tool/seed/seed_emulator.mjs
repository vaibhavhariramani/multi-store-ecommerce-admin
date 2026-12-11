// Seeds the local Firebase Emulator Suite with a small, realistic Local
// Bazaar marketplace in Jaipur: four shops, ~30 products, banners, a demo
// customer with an address and some past orders, plus a shop owner for the
// admin panel (Sharma Kirana Store) with a week of orders and counter bills.
//
// It only ever talks to the emulators: the *_EMULATOR_HOST variables are set
// before firebase-admin starts, and the "demo-" project id is one the
// Firebase tools treat as offline-only.
//
//   firebase emulators:start --only auth,firestore --project demo-local-bazaar   (terminal 1)
//   cd tool/seed && npm install && npm run seed                                   (terminal 2)
//
// Demo sign-in (admin panel): owner@example.com / demo1234
// The same data also drives the customer app (customer@example.com / demo1234).
//
// Product, shop and banner pictures are the files in ./images. Their URLs
// start with SEED_IMAGE_BASE, which must be an absolute URL. The default reads
// them from this repository on GitHub; the Docker image serves its own copy at
// http://localhost:8601/demo-images so the demo also works offline.

process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
const IMG = (process.env.SEED_IMAGE_BASE ??
  'https://raw.githubusercontent.com/vaibhavhariramani/multi-store-ecommerce-admin/main/tool/seed/images').replace(/\/$/, '');

const { initializeApp } = await import('firebase-admin/app');
const { getAuth } = await import('firebase-admin/auth');
const { getFirestore, Timestamp } = await import('firebase-admin/firestore');

initializeApp({ projectId: 'demo-local-bazaar' });
const auth = getAuth();
const db = getFirestore();

const now = Date.now();
const minutesAgo = (m) => Timestamp.fromMillis(now - m * 60_000);
const daysAgo = (d) => minutesAgo(d * 24 * 60);

// ---- Shops -------------------------------------------------------------------
const shops = [
  {
    id: 'shop-sharma-kirana', name: 'Sharma Kirana Store', category: 'cat-grocery',
    desc: 'Staples, dairy and daily needs since 1998.', phone: '+91 141 235 1180',
    address: 'Shop 4, Amrapali Marg, Vaishali Nagar, Jaipur', lat: 26.9139, lon: 75.7431,
    open: '07:00', close: '22:00', rating: 4.6, code: 'SHARMA', color: '#0F9D6C',
  },
  {
    id: 'shop-green-basket', name: 'Green Basket Fruits & Veg', category: 'cat-fruits-veg',
    desc: 'Fresh from the Muhana mandi every morning.', phone: '+91 141 278 0045',
    address: 'Queens Road, near Gandhi Path, Jaipur', lat: 26.9035, lon: 75.7550,
    open: '06:30', close: '21:00', rating: 4.8, code: 'GREENB', color: '#2E7D32',
  },
  {
    id: 'shop-jain-medicos', name: 'Jain Medicos', category: 'cat-pharmacy',
    desc: 'Medicines, first aid and wellness. Pharmacist on duty.', phone: '+91 141 401 2290',
    address: 'C-Scheme, Ashok Marg, Jaipur', lat: 26.9086, lon: 75.8010,
    open: '08:00', close: '23:00', rating: 4.5, code: 'JAINMD', color: '#1565C0',
  },
  {
    id: 'shop-gupta-bakery', name: 'Gupta Bakery', category: 'cat-bakery',
    desc: 'Breads, cakes and rusks baked every morning.', phone: '+91 141 236 7781',
    address: 'Malviya Nagar, Sector 6, Jaipur', lat: 26.8530, lon: 75.8050,
    open: '07:00', close: '21:30', rating: 4.7, code: 'GUPTAB', color: '#B5651D',
  },
];

const categories = [
  { id: 'cat-grocery', name: 'Grocery' },
  { id: 'cat-fruits-veg', name: 'Fruits & Veg' },
  { id: 'cat-pharmacy', name: 'Pharmacy' },
  { id: 'cat-bakery', name: 'Bakery' },
];

// [shopId, sku, name, category, price, mrp, unit/description]
const products = [
  ['shop-sharma-kirana', 'atta', 'Whole Wheat Atta 5 kg', 'Staples', 265, 299, 'Stone-ground whole wheat flour.'],
  ['shop-sharma-kirana', 'basmati-rice', 'Basmati Rice 1 kg', 'Staples', 149, 175, 'Long-grain, aged basmati.'],
  ['shop-sharma-kirana', 'toor-dal', 'Toor Dal 1 kg', 'Staples', 168, 180, 'Unpolished arhar dal.'],
  ['shop-sharma-kirana', 'mustard-oil', 'Kachi Ghani Mustard Oil 1 L', 'Oils', 189, 210, 'Cold-pressed mustard oil.'],
  ['shop-sharma-kirana', 'masala-chai', 'Masala Chai 250 g', 'Beverages', 135, 150, 'Assam CTC with cardamom and ginger.'],
  ['shop-sharma-kirana', 'sugar', 'Sugar 1 kg', 'Staples', 48, 52, 'Refined white sugar.'],
  ['shop-sharma-kirana', 'ghee', 'Desi Ghee 500 ml', 'Dairy', 335, 360, 'Pure cow ghee.'],
  ['shop-sharma-kirana', 'paneer', 'Fresh Paneer 200 g', 'Dairy', 90, 95, 'Soft malai paneer, made today.'],
  ['shop-sharma-kirana', 'milk', 'Toned Milk 1 L', 'Dairy', 56, 56, 'Fresh toned milk from the local dairy.'],
  ['shop-sharma-kirana', 'eggs', 'Farm Eggs, 12 pack', 'Dairy', 84, 90, 'Brown eggs from local farms.'],
  ['shop-green-basket', 'tomatoes', 'Tomatoes 1 kg', 'Vegetables', 32, 40, 'Ripe desi tomatoes.'],
  ['shop-green-basket', 'onions', 'Onions 1 kg', 'Vegetables', 38, 45, 'Nashik red onions.'],
  ['shop-green-basket', 'potatoes', 'Potatoes 1 kg', 'Vegetables', 28, 32, 'Agra potatoes.'],
  ['shop-green-basket', 'spinach', 'Palak (Spinach) 250 g', 'Vegetables', 20, 25, 'Fresh bunch, washed.'],
  ['shop-green-basket', 'carrots', 'Carrots 500 g', 'Vegetables', 30, 35, 'Sweet winter carrots.'],
  ['shop-green-basket', 'bananas', 'Bananas, 12 pcs', 'Fruits', 60, 70, 'Robusta bananas.'],
  ['shop-green-basket', 'mangoes', 'Alphonso Mangoes 1 kg', 'Fruits', 299, 349, 'Ratnagiri Alphonso.'],
  ['shop-green-basket', 'apples', 'Shimla Apples 1 kg', 'Fruits', 160, 180, 'Crisp Royal Delicious.'],
  ['shop-green-basket', 'lemons', 'Lemons 250 g', 'Fruits', 25, 30, 'Juicy nimbu.'],
  ['shop-green-basket', 'grapes', 'Green Grapes 500 g', 'Fruits', 70, 80, 'Seedless Nashik grapes.'],
  ['shop-jain-medicos', 'paracetamol', 'Paracetamol 500 mg, 15 tabs', 'Medicines', 30, 32, 'For fever and mild pain.'],
  ['shop-jain-medicos', 'bandages', 'Adhesive Bandages, 20 pcs', 'First aid', 45, 50, 'Waterproof strips.'],
  ['shop-jain-medicos', 'thermometer', 'Digital Thermometer', 'Devices', 199, 250, 'Reads in 10 seconds.'],
  ['shop-jain-medicos', 'hand-sanitiser', 'Hand Sanitiser 500 ml', 'Hygiene', 120, 150, '70% alcohol gel.'],
  ['shop-jain-medicos', 'face-masks', 'Face Masks, 10 pcs', 'Hygiene', 99, 120, '3-ply surgical masks.'],
  ['shop-jain-medicos', 'vitamin-c', 'Vitamin C Chewables, 30 tabs', 'Wellness', 145, 160, 'Orange flavour.'],
  ['shop-gupta-bakery', 'bread', 'Whole Wheat Bread 400 g', 'Breads', 45, 50, 'Baked this morning.'],
  ['shop-gupta-bakery', 'croissant', 'Butter Croissant, 2 pcs', 'Breads', 90, 100, 'Flaky, all butter.'],
  ['shop-gupta-bakery', 'cake', 'Chocolate Truffle Cake 500 g', 'Cakes', 450, 500, 'Order by 6 pm for same day.'],
  ['shop-gupta-bakery', 'cookies', 'Atta Cookies 300 g', 'Cookies', 120, 130, 'Jaggery and whole wheat.'],
  ['shop-gupta-bakery', 'cupcake', 'Vanilla Cupcakes, 4 pcs', 'Cakes', 160, 180, 'With buttercream.'],
  ['shop-gupta-bakery', 'rusk', 'Suji Rusk 300 g', 'Breads', 65, 70, 'Perfect with chai.'],
];

const banners = [
  { id: 'banner-fresh', image: `${IMG}/banner-fresh.jpg`, description: '20% off fruits & veg today', shop: shops[1] },
  { id: 'banner-bakery', image: `${IMG}/banner-bakery.jpg`, description: 'Gupta Bakery, now delivering', shop: shops[3] },
  { id: 'banner-pharmacy', image: `${IMG}/banner-pharmacy.jpg`, description: 'Medicines in 30 min', shop: shops[2] },
];

// ---- Users -------------------------------------------------------------------
async function ensureUser(email, password, displayName) {
  try {
    const u = await auth.getUserByEmail(email);
    return u.uid;
  } catch {
    const u = await auth.createUser({ email, password, displayName, emailVerified: true });
    return u.uid;
  }
}

const customer = { email: 'customer@example.com', password: 'demo1234', name: 'Priya Sharma', phone: '+91 98290 11223' };
const customerAddress = 'B-12, Vaishali Marg, Vaishali Nagar, Jaipur 302021';

async function clear(collection) {
  const snap = await db.collection(collection).get();
  await Promise.all(snap.docs.map((d) => d.ref.delete()));
}

for (const c of ['Shops', 'Products', 'ShopCategories', 'Banners', 'OnlineOrders', 'Items', 'PlatformConfig', 'Regions', 'Bills']) {
  await clear(c);
}

await db.collection('PlatformConfig').doc('delivery').set({ radiusKm: 50 });
await db.collection('Regions').doc('Jaipur').set({ Country: 'India', RegionHeadID: '', ShopsList: shops.map((s) => s.id) });

for (const c of categories) {
  await db.collection('ShopCategories').doc(c.id).set({
    id: c.id,
    CategoryName: c.name,
    CategoryPicture: `${IMG}/${c.id}.jpg`,
    Shops: shops.filter((s) => s.category === c.id).map((s) => s.id),
  });
}

for (const s of shops) {
  await db.collection('Shops').doc(s.id).set({
    id: s.id,
    ShopId: s.id,
    name: s.name,
    desc: s.desc,
    image: [`${IMG}/${s.id}.jpg`],
    imgToken: `${IMG}/${s.id}.jpg`,
    bannerUrls: [],
    brandColor: s.color,
    // The customer app matches shops to categories by category *name*.
    ShopCategory: categories.find((c) => c.id === s.category).name,
    City: 'Jaipur',
    Country: 'India',
    regionId: 'Jaipur',
    address: s.address,
    phone_number: s.phone,
    latitude: s.lat,
    longitude: s.lon,
    opening_time: s.open,
    closing_time: s.close,
    rating: s.rating,
    storeCode: s.code,
    currencyType: 'INR',
    isactive: true,
    url: '',
    shopAdmin: '',
  });
}

for (const [shopId, sku, name, category, price, mrp, description] of products) {
  await db.collection('Products').doc(sku).set({
    barcode: sku,
    name,
    description,
    category,
    brand: '',
    image: `${IMG}/${sku}.jpg`,
    price,
    mrp,
    // `discount` is the schema's *offer price* for time-limited deals; plain
    // products leave it out and show `mrp` struck through instead.
    quantity: 40,
    shopId,
    regionId: 'Jaipur',
    Country: 'India',
    currencyType: 'INR',
    dealType: 'NONE',
    isPublished: true,
    createdOn: daysAgo(20),
  });
}

for (const b of banners) {
  await db.collection('Banners').doc(b.id).set({
    id: b.id,
    image: b.image,
    description: b.description,
    link_url: '',
    latitude: b.shop.lat,
    longitude: b.shop.lon,
    area: 'Jaipur',
  });
}

const customerUid = await ensureUser(customer.email, customer.password, customer.name);
await db.collection('Users').doc(customerUid).set({
  uid: customerUid,
  fullName: customer.name,
  fullname: customer.name,
  email: customer.email,
  phone: customer.phone,
  photoUrl: '',
  provider: 'password',
  userType: 'CUSTOMER',
  address: customerAddress,
  createdAt: daysAgo(60),
});
await clear(`Users/${customerUid}/Addresses`).catch(() => {});
await db.collection('Users').doc(customerUid).collection('Addresses').doc('home').set({
  label: 'Home', fullAddress: customerAddress, phone: customer.phone,
  latitude: 26.9124, longitude: 75.7466, isDefault: true,
});

// Past orders for the demo customer, in different states.
const orders = [
  { shop: shops[0], status: 'delivered', placed: daysAgo(6), items: [['atta', 1], ['toor-dal', 2], ['ghee', 1]] },
  { shop: shops[1], status: 'delivered', placed: daysAgo(3), items: [['mangoes', 1], ['tomatoes', 2], ['spinach', 2]] },
  { shop: shops[3], status: 'out_for_delivery', placed: minutesAgo(25), items: [['bread', 1], ['croissant', 1], ['cake', 1]] },
  { shop: shops[2], status: 'placed', placed: minutesAgo(4), items: [['paracetamol', 1], ['hand-sanitiser', 1]] },
];
const bySku = Object.fromEntries(products.map((p) => [p[1], p]));
for (const o of orders) {
  const ref = db.collection('OnlineOrders').doc();
  const lines = o.items.map(([sku, qty]) => ({ sku, qty, p: bySku[sku] }));
  const total = lines.reduce((t, l) => t + l.p[4] * l.qty, 0);
  await ref.set({
    id: ref.id, cartId: ref.id, orderNumber: ref.id,
    shopId: o.shop.id, merchantId: '', customerUid,
    name: customer.name, phone: customer.phone, address: customerAddress,
    latitude: 26.9124, longitude: 75.7466, pincode: '302021',
    total, currencyType: 'INR', status: o.status,
    paymentMethod: 'COD', paymentStatus: o.status === 'delivered' ? 'paid' : 'pending',
    deliveryMethod: 'delivery', deliveryCharges: '0',
    DateOfDelivery: o.status === 'delivered' ? Timestamp.fromMillis(o.placed.toMillis() + 40 * 60_000) : null,
    riderId: null, riderName: o.status === 'out_for_delivery' ? 'Arjun Meena' : null,
    riderPhone: o.status === 'out_for_delivery' ? '+91 98290 41234' : null,
    dateOfOrder: o.placed, booking: o.placed,
  });
  for (const l of lines) {
    await db.collection('Items').add({
      orderID: ref.id, productId: l.sku, name: l.p[2], image: `${IMG}/${l.sku}.jpg`,
      description: l.p[2], pieces: l.qty, price: l.p[4], total: l.p[4] * l.qty,
    });
  }
}

// ---- Shop owner for the admin panel -----------------------------------------
const owner = { email: 'owner@example.com', password: 'demo1234', name: 'Rakesh Sharma', phone: '+91 98290 55667' };
const ownerUid = await ensureUser(owner.email, owner.password, owner.name);
await db.collection('Users').doc(ownerUid).set({
  id: ownerUid,
  uid: ownerUid,
  fullname: owner.name,
  email: owner.email,
  phone: owner.phone,
  imgToken: '',
  userType: 'SHOP_ADMIN',
  Country: 'India',
  regionId: 'Jaipur',
  createdAt: daysAgo(90),
});
await db.collection('Shops').doc(shops[0].id).update({ shopAdmin: ownerUid });

// A busier week for Sharma Kirana, so the dashboard and order list have
// something in every state.
const shoppers = [
  ['Anjali Verma', '+91 98281 20311', 'C-41, Malviya Nagar, Jaipur 302017'],
  ['Rohit Agarwal', '+91 94140 77102', '12, Shanti Path, Tilak Nagar, Jaipur 302004'],
  ['Neha Choudhary', '+91 99280 64410', 'Flat 302, Green Heights, Mansarovar, Jaipur 302020'],
  ['Vikram Singh', '+91 98870 15229', '7, Civil Lines, Jaipur 302006'],
  ['Sunita Joshi', '+91 97830 48801', 'D-9, Bapu Nagar, Jaipur 302015'],
];
const kiranaSkus = products.filter((p) => p[0] === shops[0].id).map((p) => p[1]);
const ownerOrders = [
  ['placed', minutesAgo(2), 0, [[0, 1], [3, 2]]],
  ['confirmed', minutesAgo(11), 1, [[1, 1], [2, 1], [5, 1]]],
  ['preparing', minutesAgo(18), 2, [[4, 2], [6, 1]]],
  ['ready_for_pickup', minutesAgo(32), 3, [[0, 2], [7, 1]]],
  ['out_for_delivery', minutesAgo(47), 4, [[2, 1], [3, 1], [1, 1]]],
  ['delivered', daysAgo(1), 0, [[5, 2], [6, 2]]],
  ['delivered', daysAgo(2), 1, [[0, 1], [4, 1], [7, 2]]],
  ['cancelled', daysAgo(4), 2, [[3, 3]]],
];
// Delivered orders over the past year, so the order-volume chart has a story.
const monthsAgo = (m, day) => {
  const d = new Date(now); d.setDate(1); d.setMonth(d.getMonth() - m); d.setDate(day);
  return Timestamp.fromDate(d);
};
[2, 3, 3, 4, 5, 4, 6, 7, 6, 8, 9].forEach((count, i) => {
  const m = 11 - i;
  for (let k = 0; k < count; k++) {
    ownerOrders.push(['delivered', monthsAgo(m, 2 + ((k * 7) % 25)), (k + m) % shoppers.length, [[k + m, 1 + (k % 2)], [k + 3, 1]]]);
  }
});

for (const [status, placed, who, items] of ownerOrders) {
  const [name, phone, address] = shoppers[who];
  const ref = db.collection('OnlineOrders').doc();
  const lines = items.map(([i, qty]) => ({ p: bySku[kiranaSkus[i % kiranaSkus.length]], qty }));
  const total = lines.reduce((t, l) => t + l.p[4] * l.qty, 0);
  await ref.set({
    id: ref.id, cartId: ref.id, orderNumber: ref.id,
    shopId: shops[0].id, merchantId: ownerUid, customerUid: '',
    name, phone, address, latitude: 26.88, longitude: 75.79, pincode: address.slice(-6),
    total, currencyType: 'INR', status,
    paymentMethod: 'COD', paymentStatus: status === 'delivered' ? 'paid' : 'pending',
    deliveryMethod: 'delivery', deliveryCharges: '0',
    DateOfDelivery: status === 'delivered' ? Timestamp.fromMillis(placed.toMillis() + 35 * 60_000) : null,
    riderId: null,
    riderName: ['out_for_delivery', 'delivered'].includes(status) ? 'Arjun Meena' : null,
    riderPhone: ['out_for_delivery', 'delivered'].includes(status) ? '+91 98290 41234' : null,
    dateOfOrder: placed, booking: placed,
  });
  for (const l of lines) {
    await db.collection('Items').add({
      orderID: ref.id, productId: l.p[1], name: l.p[2], image: `${IMG}/${l.p[1]}.jpg`,
      description: l.p[2], pieces: l.qty, price: l.p[4], total: l.p[4] * l.qty,
    });
  }
}

// Walk-in sales billed at the counter (point of sale).
const bills = [
  [minutesAgo(40), 'Walk-in', '', [[0, 1], [6, 1]]],
  [minutesAgo(95), 'Meena Gupta', '+91 98290 33001', [[1, 2], [3, 1]]],
  [daysAgo(1), 'Walk-in', '', [[2, 1]]],
  [daysAgo(2), 'Karan Mehta', '+91 94130 22018', [[4, 1], [5, 1], [7, 1]]],
];
let billNo = 1041;
for (const [createdAt, customerName, customerContact, items] of bills) {
  const lines = items.map(([i, qty]) => {
    const p = bySku[kiranaSkus[i % kiranaSkus.length]];
    return { productId: p[1], name: p[2], price: p[4], quantity: qty, lineTotal: p[4] * qty };
  });
  const invoiceNumber = `SK-${billNo++}`;
  await db.collection('Bills').doc(invoiceNumber).set({
    invoiceNumber, shopId: shops[0].id, regionId: 'Jaipur', Country: 'India',
    items: lines, total: lines.reduce((t, l) => t + l.lineTotal, 0),
    customerName, customerContact, createdBy: ownerUid, pdfUrl: null, createdAt,
  });
}

console.log(`Seeded ${shops.length} shops, ${products.length} products, ${banners.length} banners, ${orders.length + ownerOrders.length} orders and ${bills.length} counter bills.`);
console.log(`Demo customer: ${customer.email} / ${customer.password}`);
console.log(`Demo shop owner: ${owner.email} / ${owner.password} (${shops[0].name})`);
process.exit(0);
