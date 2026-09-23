# I Took Inspiration From Shopify to Build a Multi-Store Ecommerce Platform With Flutter, GetX, and Firebase

In the [previous article](./01-how-shopify-works.md), I went deep into how Shopify actually works — pods, the Sorting Hat, the majestic monolith, Vitess, and how a leaky bucket and a signed cookie once saved the platform from a Kylie Cosmetics flash sale.

This article is the opposite direction: **not "how does the billion-dollar version work," but "what happens when you take the same ideas and build the smallest honest version of them yourself."**

The result is **Local Bazaar** — a multi-store ecommerce admin panel and storefront platform built with:

```text
Flutter
   +
GetX
   +
Firebase Authentication
   +
Cloud Firestore
   +
Firebase Storage
   +
Cloud Functions
```

👉 Live admin panel: [local-bazaar-admin-panel.web.app](https://local-bazaar-admin-panel.web.app/)
👉 Source: [github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App — `getx-architecture` branch](https://github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App/tree/getx-architecture)

A neighborhood grocer or a small bakery doesn't need "an app." They need a way to say: here's what I sell, here's what's in stock, here's how you order it, here's how I get paid — without hiring a developer. That's the actual problem Shopify solved for millions of small merchants. Local Bazaar is my attempt at solving the same problem, at a scale where I don't need Shopify's infrastructure to do it — just Shopify's *thinking*.

---

## First, what are we actually building?

Imagine several independent shops:

```text
Shop A
Shop B
Shop C
Shop D
```

Each one needs its own products, orders, storefront, settings, customers, and admin users — but I don't want to build and deploy a separate app per shop. I want:

```text
                   LOCAL BAZAAR

                   One Platform
                        │
          ┌─────────────┼─────────────┐
          ▼             ▼             ▼
        Shop A         Shop B        Shop C
        Store          Store         Store
```

That's a **multi-tenant application**. A tenant is an independent business sharing the platform. In our case, `tenant = shop`, and that one decision — same as it was for Shopify in 2014 — shapes almost everything downstream.

---

## Same problem, deliberately smaller answer

Article one spent a lot of time on how Shopify isolates tenants: **pods** — a fully separate MySQL, Redis, Memcached, and job-worker pool per group of shops, with a Sorting Hat router deciding which pod owns which request. That's *physical* isolation: different shops literally run on different infrastructure.

I don't need that yet, and pretending I do would be over-engineering for an audience of dozens of shops instead of a million. So Local Bazaar uses what I'd call **logical multi-tenancy** instead:

```text
                 LOCAL BAZAAR (today)

                 One Firestore project
                         │
        ┌────────────────┼────────────────┐
        ▼                ▼                ▼
   Products          Orders            Shops
  (shopId: A)       (shopId: A)      (doc: A)
   Products          Orders
  (shopId: B)       (shopId: B)
```

Every shop-owned document — products, orders, bills — carries a `shopId` field. There's no per-merchant database and no per-merchant infrastructure; isolation is a **query filter** (`where('shopId', isEqualTo: shopId)`) enforced twice — once client-side so the app only ever asks for one shop's data, and again, non-negotiably, in `firestore.rules`, so a compromised or buggy client can't read or write another shop's documents even if it tried. That second enforcement point is the part that actually matters for security; the query filter alone is just a performance/convenience layer.

This is architecturally closer to **Shopify circa 2014** — sharded data, shared everything else — than to Shopify today. That's a completely deliberate tradeoff, not a gap I haven't gotten to: pods exist to solve a blast-radius problem that only shows up once one noisy tenant can meaningfully degrade service for everyone else sharing infrastructure. At Local Bazaar's current scale, a single Firestore project comfortably serves every shop without one shop's traffic threatening another's — the day that stops being true is the day "pods" stops being a Shopify-only word in this project. Building that isolation layer today, before it's needed, would just be infrastructure nobody's using yet.

---

## How a new store actually comes into existence

Here's the concrete flow, end to end, when an admin sets up a new shop — this is the part that answers "how does a new store get created and end up in front of customers."

**1. The shop document.** Creating a shop writes a `Shops/{shopId}` document — name, category, region, currency, brand color, license window. This is the tenant's root identity, the equivalent of Shopify minting you a `*.myshopify.com` subdomain the moment you sign up.

**2. A reserved, unique slug.** A separate `StoreCodes/{code} → shopId` mapping reserves a clean, URL-safe code for the storefront (validated against a pattern and a reserved-words list so nobody accidentally claims `admin` or `api`). This is the same idea as Shopify's subdomain system, just simpler: one flat lookup table instead of DNS-level routing.

**3. A storefront draft.** A `Shops/{shopId}/Storefront/draft` document is created, and the merchant starts configuring it — colors, fonts, banners, navigation, page layout — entirely in draft. Nothing here is visible to a single customer yet.

**4. Publish.** When the merchant is happy, one action copies draft → published:

```dart
Future<bool> publish(String shopId) async {
  final draftSnap = await _storefrontDoc(shopId, 'draft').get();
  // ...snapshots draft onto `published` — the Client App only ever
  // reads `published`, so nothing goes live until this runs.
}
```

That one rule — **the customer-facing app only ever reads `published`, never `draft`** — is doing an enormous amount of work for very little code. It's the exact same trick behind Shopify's theme editor: a merchant can redesign their entire storefront, refresh it fifty times, get it wrong, and a live customer never sees a single flicker of that process, because the live surface is reading a completely different document than the one being edited.

**5. It's already live — because there was never a separate "sync" step.** This is the biggest practical difference from Shopify's architecture, and it's a difference that comes entirely from scale, not from being smarter. Shopify has to route a customer's request through a Sorting Hat to the *correct pod* before it can even reach the right database. Local Bazaar has one shared Firestore project, and the Client App holds a live Firestore listener (a GetX-reactive `.snapshots()` stream) on published shop and product data. The instant `publish()` writes that document, every client already listening receives the update — there's no batch job, no cache to bust, no CDN purge, no cross-service message to send. **"Sync" isn't a step we built. It's a side effect of both apps reading the same database in real time.**

That's a genuinely fun thing to internalize: a huge amount of what makes Shopify's architecture *look* complicated is infrastructure whose entire purpose is re-creating the property Firestore gives you for free at small scale — "when data changes, everyone who's listening finds out immediately." Shopify needs the Sorting Hat and pod routing because a single logical database stopped being an option once they had to isolate tenants from each other. We get to skip straight to the property Shopify is *rebuilding infrastructure to preserve*, precisely because we haven't needed to give it up yet.

```text
Admin: publish()
        │
        ▼
Shops/{id}/Storefront/published   ◄── one Firestore write
        │
        │   (Firestore's own realtime layer —
        │    no custom sync code)
        ▼
Client App's live listener fires
        │
        ▼
Storefront re-renders with new data
```

---

## The storefront theme system, and why it's a closed list of choices

[`StorefrontConfig`](../../lib/models/storefront/storefront_config.dart) models the theme itself: primary/secondary/accent colors, and a **closed** set of button styles (`rounded` / `pill` / `square`) and font families — not free-form CSS. That constraint is a direct, conscious echo of something article one covered: Shopify's Liquid theme engine is deliberately constrained too, and part of the reason is that unconstrained per-merchant markup is both a security surface and a caching nightmare. Here, the reasoning is simpler but points the same direction: the Client App only ever has to know how to render a fixed, finite set of button styles and fonts, never parse or trust arbitrary styling from a merchant. Smaller stakes than Shopify's, same underlying instinct — **constrain the customization surface to what you can safely and predictably render.**

The actual editing experience lives across a handful of GetX modules — appearance, banners, navigation, pages — plus a live preview screen, so a merchant sees roughly what a customer will see before ever hitting publish.

## The operations dashboard

Everything else in the admin app is the private half Shopify calls "the Admin": product management (a single consolidated screen with status filters — All / Published / Scheduled / Hot Deals — replacing what used to be five overlapping, partly-dead screens), an orders table with real status filtering and search, billing/POS, a customer list, and a Team & Permissions screen so a shop owner can bring on staff with scoped access instead of sharing their own login. None of it is reachable from outside the admin app, and none of it is visible to a shopper — the same public/private split article one described between Shopify Admin and a Shopify storefront.

---

## The part I'm building toward: nearby stores by GPS

This is the feature that actually makes Local Bazaar different from "a smaller Shopify," and it's worth being precise about what's real today versus what's the target, because this is the one place where I'd rather under-claim than over-claim.

**The goal:** a customer opens the Client App, the app reads their GPS location, and shows them the shops and superstores actually near them — a hyperlocal discovery feed, not a global catalog. Shopify never has to solve this problem, because Shopify stores aren't inherently tied to a physical location a shopper is standing near; Local Bazaar's entire premise is that they are.

**The target architecture** looks like this: each shop's location stored as a real geospatial type (a `GeoPoint`, or a geohash for efficient range queries), the customer's live location captured on the client, and a proximity query — "give me shops within N kilometers of this point" — backed by geohash range queries (Firestore doesn't support native radius queries, so this is the standard pattern: encode location as a geohash, query a bounding box of hash prefixes, then filter precisely by real distance client-side), with a user-adjustable radius setting.

```text
Customer's GPS location
        │
        ▼
Geohash of customer's position
        │
        ▼
Query shops whose geohash falls in the
surrounding bounding box
        │
        ▼
Filter precisely by real distance (haversine)
        │
        ▼
"Nearby Merchants" + "Superstores near you"
```

**What's actually shipped today:** a straightforward fetch of shop documents, with the geospatial filtering and the "respect the radius the user picked" behavior still ahead of the query layer rather than inside it — the honest state of a feature that's mid-build, not finished. I'd rather say that plainly than dress up a placeholder as a finished geo-search feature, especially in an article about *architecture decisions*, where the whole point is showing real tradeoffs rather than a highlight reel.

The reason I'm comfortable shipping the platform in this order — storefront and product management fully real, hyperlocal discovery still catching up — is the same lesson from Shopify's own history in article one: **Shopify shipped a working store platform years before it built pods.** Isolation and discovery-at-scale are problems you earn the right to solve once the simpler, more fundamental thing — a merchant can reliably put a product online and take an order for it — is actually working end to end. Build the foundation first; build the sophisticated version of the exciting feature once the boring parts underneath it are solid.

---

## What's genuinely different from Shopify, on purpose

Shopify is a platform for *any* kind of store, sold on top of generic ecommerce. Local Bazaar is narrower by design: it assumes the merchant is a *local* business — a shop with a physical address, opening hours, and a delivery radius — because the point of the wider system this admin panel belongs to (an admin app, a customer app, and a delivery app) is "what's near me right now," not "browse the internet's entire catalog." A merchant here isn't just getting a storefront; they're becoming discoverable to customers standing a few streets away, with a delivery network that can actually reach them. The storefront is necessary infrastructure — it isn't the whole point the way it is for Shopify.

It's also honest about what it isn't yet: no payments platform, no app marketplace, no theme marketplace. One theme, configurable — not an ecosystem of installable ones. The goal was never to out-build Shopify. It was to take the one idea that actually matters for a corner-shop owner — *turn what you already sell into something people can find and order online* — and build exactly that, without the decade-plus of surface area Shopify has that a local merchant will genuinely never touch.

---

## What I actually learned by doing this backwards

Article one's closing thought was that every large system needs boundaries, and the hard part is deciding where they go. Building Local Bazaar taught me the other half of that lesson: **deciding where boundaries *don't* need to go yet is just as much a design decision, and it's the one that's easy to get wrong in the other direction** — by building Shopify-scale isolation for a platform with a handful of shops on it.

The concrete version of that, from this project specifically:

- A `shopId` filter plus rules-level enforcement is real tenant isolation — it just isn't *physical* isolation, and at this scale, it doesn't need to be.
- A draft/published pair of documents gets you Shopify's entire "edit safely, publish deliberately" theme-editor guarantee, in one boolean-shaped decision, with zero extra infrastructure.
- Realtime listeners on a shared database aren't a lesser version of Shopify's sync machinery — they're the same guarantee Shopify's routing and caching layers exist to preserve, just available for free before you've had to give it up.
- A feature that's genuinely still in progress (GPS-based nearby discovery) is worth describing honestly as in-progress. The interesting engineering story here isn't "look, it's done" — it's "here's the target design, here's what's shipped, here's why that order was the right call."

If you're building something similar — small today, with real ambitions to grow into needing Shopify's kind of isolation later — my honest advice is: don't build the pod architecture on day one. Build the `shopId` filter, enforce it in your security rules, get a merchant a working storefront and a working order flow, and let the scale you actually hit tell you when it's time to go earn the more expensive architecture.

---

## Links

- Live admin panel: [local-bazaar-admin-panel.web.app](https://local-bazaar-admin-panel.web.app/)
- Source code: [github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App — `getx-architecture` branch](https://github.com/vaibhavhariramani/VDS-Admin-Panel-Ecommerce-App/tree/getx-architecture)
- Previous article: [How Shopify Actually Works: A Deep Dive Into the Architecture Behind Millions of Online Stores](./01-how-shopify-works.md)

---

## Thank you for reading ❤️

If this was useful, a few 👏🏻 claps go a long way, and if you're building something similar, I'd love to hear what boundaries you drew and why — that's the part of these projects I find most interesting to compare notes on.

Happy coding ❤️
