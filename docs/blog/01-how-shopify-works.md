# How Shopify Actually Works: A Deep Dive Into the Architecture Behind Millions of Online Stores

Have you ever wondered what actually happens when you open a Shopify store, add a product, place an order, or change something from the Shopify Admin?

From the outside, it looks very simple.

You log in. You add a product. You change the theme. A customer visits your store. They place an order. Done.

But behind that simple experience is one of the more interesting engineering problems in the industry, at a scale that's hard to even say out loud: on Black Friday–Cyber Monday 2025, Shopify's merchants pulled in **$14.6 billion in sales**, and at peak, Shopify's edge was absorbing **489 million requests per minute** while its databases handled **14.8 trillion queries and 1.75 trillion writes** across the weekend.

That's not "run a website." That's "run hundreds of thousands of websites, all at once, all with different owners, all trusting you not to let one merchant's flash sale take down another merchant's store."

So the real question this article answers is:

**How do you run over a million independent online stores on the same platform without mixing their data, slowing everyone down, or letting one shop's bad day become everyone's bad day?**

I'm not going to assume you already know system design. We'll start from the basics and slowly climb toward the real vocabulary Shopify's own engineers use: **pods, sharding, Sorting Hat, the majestic monolith, Vitess, scriptable load balancers, and checkout extensibility.**

> **Note on sourcing:** Shopify's complete production architecture isn't public, but its engineering team writes about it more openly than almost any company its size. Every specific claim, number, and internal name in this article (Sorting Hat, pods, Packwerk, Genghis, etc.) comes from Shopify's own engineering blog, its developer docs, or reporting that cites Shopify engineers directly — all linked in Sources at the end. Where I'm building a simplified mental model rather than repeating a documented fact, I say so.

---

## So, what exactly is Shopify?

The easiest way to think about Shopify is:

**Shopify is a platform that lets businesses build and operate their own online stores, without those businesses having to build or operate any infrastructure themselves.**

A merchant uses Shopify to manage products, inventory, orders, customers, payments, store configuration, themes, marketing, and analytics. At the same time, customers are out there interacting with the merchant's storefront — a public website that looks nothing like the Shopify Admin.

```text
                         SHOPIFY

                    Merchant / Admin
                          │
                          ▼
                   Commerce Platform
                    /           \
                   /             \
                  ▼               ▼
          Storefront          Background Work
              │                    │
              ▼                    ▼
          Customers         Analytics / Jobs /
                            Notifications /
                            Fulfilment
```

The interesting question is what's actually inside "Commerce Platform." That's where thirteen-plus years of hard-won engineering decisions live.

---

## The biggest problem: Shopify is not one store

Picture four merchants on Shopify:

```text
Shop A → 100 products
Shop B → 10,000 products
Shop C → 500 products
Shop D → 100,000 products, about to run a flash sale
```

Now imagine the simplest possible architecture:

```text
              ┌────────────────────┐
Shop A ──────►│                    │
Shop B ──────►│    One Backend     │
Shop C ──────►│    One Database    │
Shop D ──────►│                    │
              └────────────────────┘
```

It works — until Shop D's flash sale starts.

This isn't a hypothetical. In **February 2016**, Kylie Cosmetics ran a sale so intense that traffic didn't just slow her own store down — it **took down every other merchant sharing her database shard.** That single incident is a big part of why Shopify's infrastructure looks the way it does today, and we'll come back to it.

So we have two problems to solve, and they are genuinely different problems:

**Problem 1 — Scale.** More shops, more customers, more requests than any single database or server can handle.

**Problem 2 — Isolation.** One shop's traffic spike, bad query, or outage should not be able to reach across and hurt every other shop.

You can solve #1 without solving #2 — and for years, Shopify did exactly that, in a way that eventually caused the Kylie Cosmetics incident.

---

## Act one: sharding (2014)

Long before "pods" entered Shopify's vocabulary, the fix for "one database is too small" was **sharding**.

```text
             MySQL (one database)
          -------------------------
                Everything
```

becomes:

```text
Shop A → Database 1 (shard 1)
Shop B → Database 2 (shard 2)
Shop C → Database 3 (shard 3)
Shop D → Database 4 (shard 4)
```

Shopify introduced this shard-per-partition model in 2014: each shard holds a slice of the overall merchant data, and shops are distributed across shards by deterministic rules. This is a completely standard scaling move — instead of one giant database, you run several smaller ones and route each shop's data to one of them.

It solves Problem 1. It does *not* solve Problem 2. Notice what's still shared in this picture: the application servers, the cache, the background job workers. The database got smaller, but the failure domain didn't. If Shop D's shard gets hammered, or if a shared app-server pool gets saturated by one merchant's traffic, everyone sitting near that resource still feels it. That's exactly the mechanism behind the Kylie Cosmetics outage — flash-sale traffic didn't just overload one merchant's data, it took down the *shard* other merchants happened to share.

---

## Act two: Pods

Shopify's answer, and one of the most-discussed pieces of its architecture, is the **pod**.

A pod is a fully isolated slice of Shopify's infrastructure: its own MySQL instance, its own Redis, its own Memcached cluster, its own job workers — serving a fixed subset of shops. Pods can even run in different geographic regions. Critically, shared resources in a pod only ever talk to that one pod; **no action is allowed to reach across pod boundaries.**

Think of it like upgrading from one giant house to a row of separate apartment buildings:

```text
One giant house              Building A → some shops (own utilities)
└── Everybody          →     Building B → some shops (own utilities)
                              Building C → some shops (own utilities)
```

Conceptually:

```text
                         SHOPIFY

                    Load Balancer
                          │
             ┌────────────┼────────────┐
             ▼            ▼            ▼
          POD A         POD B         POD C
        ┌────────┐    ┌────────┐    ┌────────┐
        │ App    │    │ App    │    │ App    │
        │ MySQL  │    │ MySQL  │    │ MySQL  │
        │ Redis  │    │ Redis  │    │ Redis  │
        │Memcache│    │Memcache│    │Memcache│
        │ Jobs   │    │ Jobs   │    │ Jobs   │
        └────────┘    └────────┘    └────────┘
```

Shopify is explicit that these are **not Kubernetes Pods** — the name is Shopify's own term for this unit of isolation, and it predates and is unrelated to the Kubernetes concept of the same name. Don't let the naming collision confuse you if you go read the source article.

This is the shift from "shard the database" to "shard *everything a shop touches*." The database got isolated in 2014; a decade of iteration later, the entire runtime environment around a group of shops is isolated too.

---

## How does a request find the right pod? Meet the Sorting Hat

If shops are scattered across dozens of pods, every incoming request has to answer one question before anything else can happen: **which pod owns this shop?**

Shopify's answer lives at the very edge of the network, in the load-balancing layer, and it's genuinely called the **Sorting Hat** — yes, the Harry Potter reference is intentional. It's a routing layer built with **OpenResty (Nginx + Lua)**: when a request for `mystore.myshopify.com` arrives, the Sorting Hat looks up which pod that shop belongs to and attaches that information as HTTP headers — you can actually see `X-Sorting-Hat-ShopId` and `X-Sorting-Hat-PodId` on Shopify responses if you go looking.

```text
Customer
   │
   ▼
Load Balancer (edge)
   │
   ▼
Sorting Hat  (OpenResty/Lua — "which pod owns this shop?")
   │
   ▼
Correct Pod
   │
   ├── App servers
   ├── Cache
   └── Database
```

This single lookup is what makes the whole pod model work in practice. Instead of every request potentially touching any database, the platform routes deterministically to the one pod that has the data — no cross-pod joins, no cross-pod queries, no chance for one pod's problem to leak into another pod's request path.

### Why this matters: blast-radius reduction

Say you have three pods, each serving tens of thousands of shops. Something goes badly wrong in Pod A — a bad deploy, a runaway query, a hardware failure.

```text
     ┌────────────┐
     │  POD A ❌   │      Pods B and C keep serving their shops
     └────────────┘      normally. The Sorting Hat never routes
                          their traffic anywhere near Pod A.
     ┌────────────┐     ┌────────────┐
     │  POD B ✓   │     │  POD C ✓   │
     └────────────┘     └────────────┘
```

This is **blast-radius reduction**, and it's arguably the single most important idea in this whole article. Instead of "one failure → everybody affected," you engineer the system so it's "one failure → one bounded, known-size group affected." You'll see this pattern in almost every large multi-tenant system, under different names, forever.

---

## A second kind of scaling: Vitess

Pods solve isolation between *groups* of shops. But some individual applications inside Shopify's ecosystem — like the Shop app (the consumer-facing shopping app) — need to scale their *own* Rails backend and database far beyond what a single MySQL primary can take, independent of the pod model used for Shopify Core.

For that, Shopify uses **Vitess**, a database clustering system (originally built at YouTube, now a CNCF graduated project) that sits in front of MySQL and handles sharding, connection pooling, and query routing transparently, so the Rails application mostly still *thinks* it's talking to one database. Shopify has publicly documented horizontally scaling the Shop app's Rails backend this way.

This is worth calling out because it's a good example of a broader truth: **"How does Shopify scale its database?" doesn't have one answer.** Different parts of the company, built at different times for different workloads, use different tools — pods for Shopify Core's shop isolation, Vitess for horizontally scaling a specific Rails application's MySQL layer. Real architecture is rarely one clean idea applied uniformly everywhere; it's several good ideas, applied where each one actually fits.

---

## Is Shopify a microservices company?

Given everything above, you might assume the answer is "obviously, hundreds of microservices." It isn't.

Shopify has written extensively about deliberately keeping its core product as what it calls the **"Majestic Monolith"** — one large Ruby on Rails application, Shopify Core, that still handles the bulk of user-facing functionality. Rather than splitting into services, Shopify split the *monolith itself* into internal components organized around business domains:

```text
Shopify Core (one Rails app)

├── Products
├── Orders
├── Customers
├── Checkout
├── Inventory
├── Storefront-adjacent logic
└── ...dozens more domains
```

To keep this from decaying into the tangled mess "monolith" usually implies, Shopify built its own tooling to make boundaries *enforceable, not just documented*:

- **Packwerk** — an open-source tool Shopify built that enforces API boundaries between internal components, so "Orders" code can't quietly reach into "Inventory" internals just because it's technically in the same codebase.
- **Tapioca** — tooling that enforces type/coding standards across that same large codebase.

That combination is why hundreds of engineers can deploy changes to the same application dozens of times a day without it collapsing into chaos — the monolith has the internal shape of microservices (clear ownership, enforced contracts) without the operational cost of actually running hundreds of separately-deployed services.

There is exactly one place where Shopify *did* pull a piece fully out of Core into its own separately-deployed service, and it's a very deliberate exception, not a contradiction: **the Storefront Renderer.**

---

## Why the storefront got pulled out of the monolith

The **Storefront Renderer** is a standalone application whose only job is: load a merchant's Liquid theme, load the data the page needs (products, collections, inventory, images), and return HTML. Compared to everything else in Shopify Core, that's a *simple* job — but it's also the single highest-traffic path in the entire company, since it's what every single visitor hits every single time they browse a store, whether or not they ever buy anything.

That combination — simple logic, enormous and extremely spiky traffic — is exactly the profile you want to isolate and optimize independently, so Shopify did:

```text
Shopify Core (majestic monolith)
        │
        │  (storefront traffic is too big, too spiky,
        │   and too simple to keep coupled to Core)
        ▼
Storefront Renderer  (separate service)
        │
        ▼
Liquid theme + product/collection data → HTML
```

And because storefront pages for an anonymous shopper are often *identical* request after request, Shopify leans hard on caching at the edge rather than re-rendering from scratch every time. As of Shopify's current setup, storefront assets and checkout are served from a global edge built on **Fastly and Cloudflare**, with HTTP/3 enabled by default. Fastly caches the rendered HTML for logged-out visitors, caches theme assets aggressively, and resizes and caches product images on the fly, right at the edge, close to the shopper.

This creates a nice general rule for anyone building a storefront: **the more dynamic your page (per-user pricing, live "3 people are viewing this" widgets, personalized recommendations), the less cacheable it is, and the more raw render cost you pay on every request.** Shopify's theme engine (Liquid) is deliberately constrained compared to a general-purpose templating language, partly *because* that constraint keeps pages cacheable at this kind of scale.

---

## Product → Cart → Checkout → Order

Let's follow the workflow that actually makes Shopify money.

```text
Customer
   │
   ▼
Storefront (Storefront Renderer + Liquid)
   │
   ▼
Product page
   │
   ▼
Add to Cart
   │
   ▼
Checkout
   │
   ▼
Order
```

Here's a detail that surprises people: **checkout is one of the few things that stays inside the majestic monolith**, even though it's arguably the most business-critical, highest-stakes part of the whole system. Shopify's engineers have explained why: checkout has to write to an unusually large number of interconnected records in the same transaction-ish window — the order itself, payment records, shipping details, inventory decrements, and merchant payout balances. Pulling that apart into separate services would trade a hard *distributed systems* problem (partial failures across services, all touching money) for a *marginal* deployment-flexibility win. Not worth it. Sometimes the boring, unglamorous answer — "keep it in the monolith, but make the boundaries inside the monolith rock solid" — really is the correct engineering call.

What checkout does *not* have to do inline, in the request path, is everything downstream of "order successfully created":

```text
                    Order Created
                         │
              ┌──────────┼──────────┐
              ▼          ▼          ▼
          Inventory   Payment   Notification
           update    settlement     (email)
              │
              ▼
          Fulfilment kick-off
```

Redis-backed background queues handle exactly this class of work — webhook delivery to merchant apps, transactional emails, payment retries, inventory sync — asynchronously, after the customer already has their confirmation. This is the same pattern from the intro, just now with the real technology named: **do the minimum required synchronously (write the order, take the payment); move everything else that can wait into an async queue.**

---

## The Kylie Cosmetics story, part two: how Shopify actually fixed flash sales

Remember the February 2016 incident. The direct cause wasn't "too much traffic" in the abstract — it was that **every checkout session created a new MySQL record, and every step of checkout modified that same record**, so a flash sale didn't just mean more page views, it meant an avalanche of writes concentrated on one shard.

Shopify's fix is one of my favorite pieces of pragmatic engineering in this whole story: **scriptable load balancers.** Using Nginx and OpenResty's Lua module — the same technology family as the Sorting Hat — Shopify's teams could write logic that runs *at the edge*, before a request ever reaches the application, acting like middleware at the network layer instead of the app layer.

With that capability, they implemented:

- **A leaky-bucket throttle** in front of checkout: a gatekeeper that only lets a fixed number of checkout attempts through per time period. Once the bucket is full, new arrivals don't get an error — they get redirected.
- **A queue page**, rendered by Shopify but cached in Nginx (cheap to serve to huge numbers of waiting customers at once), that holds excess shoppers instead of dropping them.
- **A signed cookie** issued once someone gets through the throttle, letting them skip the queue for the rest of their session.

```text
Flash sale traffic
        │
        ▼
Scriptable load balancer (OpenResty/Lua, at the edge)
        │
   ┌────┴────┐
   ▼         ▼
Under      Over
capacity   capacity
   │         │
   ▼         ▼
Checkout   Queue page (cached, cheap to serve)
           + signed cookie once admitted
```

But the first version had an honest flaw Shopify has written about candidly: admission off the queue was essentially **random** — a lottery. Someone who joined the queue at second one had no real advantage over someone who joined at minute thirty, which is a rough experience when the whole sale might only last thirty minutes. Shopify's follow-up fix made the queue *fair*: it timestamps each shopper's first checkout attempt and uses that timestamp — compared against everyone else currently waiting — to decide who gets priority, drawing on ideas from control theory to keep this fair without needing a single centralized, stateful queue data structure that itself becomes a bottleneck.

This whole arc is a genuinely great case study in iterative engineering: ship the throttle that prevents the outage first, notice the new fairness problem your fix created, then solve *that* as a second, separate pass.

---

## Making checkout extensible without touching the monolith

If checkout has to stay inside the tightly-controlled majestic monolith, how do tens of thousands of apps customize it — custom discounts, gift-wrap options, shipping rules, upsells — without every app risking the stability of that same core code?

Shopify's current answer is **Shopify Functions**: merchant/app logic compiled to **WebAssembly** and run in a strictly sandboxed environment invoked by checkout at specific extension points (discount calculation, shipping eligibility, payment method filtering, cart validation). WASM gives near-native execution speed with hard isolation — a badly written or even malicious Function can't reach outside its sandbox to touch anything else in checkout. The buyer-facing UI half of this is handled separately by Checkout UI Extensions, which control the actual buttons, banners, and upsell widgets a shopper sees. Shopify deprecated the older, less isolated "Shopify Scripts" mechanism in favor of this model (support ended August 2024), specifically because sandboxed, compiled extensibility is a much safer way to let third-party code run near your most critical, highest-stakes code path.

This is the same lesson as the monolith-vs-microservices decision, wearing different clothes: **you don't have to break something apart to make it extensible — you can keep it unified and instead build a narrow, sandboxed extension point into it.**

---

## Where does analytics data come from?

Your transactional database — the one taking the writes during checkout — is a bad place to also run heavy analytics queries. Big aggregate dashboard queries competing for the same resources as live checkout writes is exactly the kind of cross-contamination the pod architecture exists to prevent, just inside a single pod's database this time.

Shopify's answer is a familiar pattern in large systems: **capture every change happening in the sharded, podded, transactional world, and stream it somewhere else built for analysis.** Shopify has published on doing exactly this using **Kafka Connect and Debezium** — Debezium reads MySQL's binlog (the database's own change-tracking log) and turns every insert/update/delete into an event; Kafka carries that event stream at genuinely enormous scale (Shopify's Kafka infrastructure has been reported handling up to **66 million messages per second**) out to downstream analytics and reporting systems.

```text
Order
  │
  ▼
Transactional Database (inside a pod)
  │
  └── Debezium reads the change (via MySQL binlog)
          │
          ▼
      Kafka (event stream)
          │
       ┌──┴────┐
       ▼       ▼
   Analytics Reporting / other systems
```

**Your transactional database is not automatically your analytics database.** Keeping them separate — and connecting them with an event stream instead of letting analytics queries hit the live system directly — is one of the more transferable lessons here, applicable at a fraction of Shopify's scale.

And once you have that much operational and business data flowing, you need somewhere to actually query it fast enough to be useful for humans watching dashboards in real time — Shopify has spoken about using **ClickHouse** for observability at global scale, specifically because traditional time-series/log stores buckle under the query patterns this much infrastructure produces.

---

## The main event: how Shopify actually survives Black Friday

Everything above is the architecture. This is what it looks like under maximum real-world load, and it's the best evidence that the design choices above actually work.

**BFCM 2024:** 57.3 petabytes of data moved, 10.5 trillion database queries, 1.19 trillion edge requests, 1.17 trillion database writes, peaking at 284 million requests/minute at the edge and 12 terabytes/minute of traffic.

**BFCM 2025**, one year later: 2.2 trillion edge requests, 90 petabytes served, 14.8 trillion database queries, 1.75 trillion database writes, peaking at **489 million requests/minute at the edge**, 117 million requests/minute on app servers, and 31.8 million API requests/minute — with merchants doing **$5.1 million in sales per minute** at peak, on the way to $14.6 billion for the weekend.

That kind of growth doesn't happen by luck. Shopify's own account of how they prepare is almost as interesting as the numbers themselves:

- **Genghis**, a proprietary load-testing tool, gradually ramps simulated traffic — browsing, cart adds, checkouts — across multiple GCP regions simultaneously, specifically hunting for the point where something breaks.
- **Toxiproxy** deliberately injects network failures and partitions during testing, because "what happens when everything is healthy" is the easy 90% of the question.
- Five major scale tests run from **April through October** every year, each one heavier than the last — by test four, the system was already absorbing 146 million requests/minute and over 80,000 checkouts/minute, months before the real thing.
- A **Resiliency Matrix** documents, per service, what happens when it fails, how you'd notice, and how you recover — turning "we hope it doesn't break" into an actual runbook.
- Game days surface concrete bottlenecks well before the holiday — one cycle found Kafka needed more partitions to keep analytics fresh under spike load, another found API-layer memory needed profiling, another found connection-timeout tuning to prevent pool exhaustion.

This is the part that's easy to skip past in an architecture write-up but is arguably the most important: **pods, Sorting Hat, and Vitess are the design. Genghis, Toxiproxy, and the Resiliency Matrix are the discipline that proves the design actually holds under real pressure, months before it's tested for real.** A great architecture diagram that's never been load-tested against its own worst case is just a nice picture.

---

## Shopify architecture — the complete picture

```text
                              INTERNET
                                 │
                                 ▼
                    Edge (Fastly + Cloudflare, HTTP/3)
                                 │
                                 ▼
                            Sorting Hat
                       (OpenResty/Lua router)
                                 │
                ┌────────────────┼────────────────┐
                ▼                ▼                ▼
             POD A             POD B             POD C
        ┌───────────┐     ┌───────────┐     ┌───────────┐
        │ App (Core) │     │ App (Core) │     │ App (Core) │
        │ Redis      │     │ Redis      │     │ Redis      │
        │ Memcached  │     │ Memcached  │     │ Memcached  │
        │ MySQL      │     │ MySQL      │     │ MySQL      │
        │ Job workers│     │ Job workers│     │ Job workers│
        └───────────┘     └───────────┘     └───────────┘
                │                │                │
                └────────────────┼────────────────┘
                                 ▼
                    Storefront Renderer (separate service)
                          (Liquid → HTML, cached at edge)
                                 │
                                 ▼
                        Debezium + Kafka (CDC / event stream)
                                 │
                      ┌──────────┼──────────┐
                      ▼          ▼          ▼
                 ClickHouse   Reporting   Integrations
                (observability)
```

And at the workflow level:

```text
Merchant
   │
   ▼
Admin (majestic monolith)
   │
   ▼
Products / Orders / Store config
   │
   ▼
Commerce Backend
   │
   ├──────────────► Storefront Renderer → Customer
   │
   └──────────────► Redis-backed background jobs
                      (email, webhooks, inventory sync, payouts)
```

---

## So what did I actually learn from Shopify?

For me, the biggest lesson isn't "Shopify uses MySQL" or "Shopify uses Kafka" or even "Shopify invented pods." It's this:

> **Every large system needs boundaries, and the hardest part is deciding where they go.**

Shopify's history is basically a sequence of boundary decisions, each one made in response to a real, specific pain:

- Database too big → shard it (2014).
- Sharded database still shares blast radius with everything else → wrap the whole runtime in a pod.
- Requests need to find the right pod → build a router (Sorting Hat) whose only job is that lookup.
- One app's database needs finer-grained horizontal scaling than the pod model gives it → bring in Vitess for that specific case.
- A monolith risks becoming unmaintainable at scale → don't break it into services, enforce internal boundaries instead (Packwerk, Tapioca).
- One workload (storefront rendering) is simple but disproportionately huge → that's the one thing worth extracting into its own service.
- Checkout is too interconnected to safely split → keep it unified, but make it safely *extensible* instead (Shopify Functions in WASM).
- A flash sale can overwhelm a shard through pure write volume → throttle and queue at the edge, then iterate on making that queue fair.
- Transactional and analytical workloads compete for the same resources → separate them with a change-data-capture event stream.
- You can't trust a new architecture until you've broken it on purpose first → Genghis, Toxiproxy, and months of scale testing before the real Black Friday arrives.

Once you see the pattern — *identify what's shared, decide what actually needs to be isolated, build the narrowest possible mechanism to do that isolation* — the rest of the architecture stops looking like a wall of buzzwords and starts looking like a series of very reasonable answers to very specific, very expensive problems.

And that's exactly the mindset I wanted to carry into my own project, at a scale about six orders of magnitude smaller than Shopify's, before writing a single line of it.

In the next article, I'll show how these ideas — tenant isolation, a draft/publish pipeline for the storefront, keeping the "checkout-equivalent" logic in one place — show up in a much smaller multi-store platform I built using **Flutter, GetX, and Firebase**, and where I deliberately chose *not* to build Shopify's version of a problem because my scale doesn't need it yet.

---

## Sources

- [Shopify Engineering — A Pods Architecture To Allow Shopify To Scale](https://shopify.engineering/a-pods-architecture-to-allow-shopify-to-scale)
- [Shopify Engineering — Shard Balancing: Moving Shops Confidently with Zero-Downtime at Terabyte-Scale](https://shopify.engineering/mysql-database-shard-balancing-terabyte-scale)
- [Shopify Engineering — Horizontally Scaling the Rails Backend of Shop App with Vitess](https://shopify.engineering/horizontally-scaling-the-rails-backend-of-shop-app-with-vitess)
- [Shopify Engineering — Surviving Flashes of High-Write Traffic Using Scriptable Load Balancers (Part I)](https://shopify.engineering/surviving-flashes-of-high-write-traffic-using-scriptable-load-balancers-part-i)
- [Shopify Engineering — Surviving Flashes of High-Write Traffic Using Scriptable Load Balancers (Part II)](https://shopify.engineering/surviving-flashes-of-high-write-traffic-using-scriptable-load-balancers-part-ii)
- [Shopify Engineering — Capturing Every Change From Shopify's Sharded Monolith](https://shopify.engineering/capturing-every-change-shopify-sharded-monolith)
- [Shopify Engineering — Simplify, Batch, and Cache: Optimizing Server-Side Storefront Rendering](https://shopify.engineering/simplify-batch-cache-optimized-server-side-storefront-rendering)
- [Shopify Engineering — How We Prepare Shopify for BFCM (2025)](https://shopify.engineering/bfcm-readiness-2025)
- [Shopify — Shopify Merchants Achieve Record-Breaking $14.6 Billion in Black Friday–Cyber Monday Sales](https://www.shopify.com/investors/press-releases/shopify-merchants-achieve-record-breaking-14-6-billion-in-black-friday-cyber-monday-sales)
- [ClickHouse — Shopify Powers Observability for Global-Scale Commerce with ClickHouse](https://clickhouse.com/blog/shopify-observability-at-global-scale)
- [Shopify Developers — Theme Architecture](https://shopify.dev/docs/storefronts/themes/architecture)
- [Shopify Developers — Storefront API](https://shopify.dev/docs/storefronts/headless/building-with-the-storefront-api)
- [Shopify Help Center — Protecting Your Store From Selling to Bots](https://help.shopify.com/en/manual/checkout-settings/bot-protection)
- [The Pragmatic Engineer — How Shopify Built Its Live Globe for Black Friday](https://newsletter.pragmaticengineer.com/p/shopify-black-friday)
- [Tech World With Milan — Inside Shopify's Modular Monolith](https://newsletter.techworld-with-milan.com/p/inside-shopifys-modular-monolith)
- [ByteByteGo — Shopify Tech Stack](https://blog.bytebytego.com/p/shopify-tech-stack)
- [ByteByteGo — How Shopify Manages Its Petabyte-Scale MySQL Database](https://blog.bytebytego.com/p/how-shopify-manages-its-petabyte)

> **Note:** Shopify's complete production architecture is private and changes continuously. This article is a synthesis of Shopify's own public engineering writing and credible third-party reporting that cites Shopify directly — it is a mental model, not an internal document.

---

## If you want to go deeper

A few other hands-on articles where I try to understand a technology by actually building something with it:

- [Have You Ever Wondered How ChatGPT Actually Works?](https://medium.com/@vaibhavji/have-you-ever-wondered-how-chatgpt-actually-works-52348bd6e12d)
- [I Built My Own LLM From Scratch — Here's How You Can Too](https://medium.com/@vaibhavji/i-built-my-own-llm-from-scratch-heres-how-you-can-too-1718d18007dd)
- [Create AWS EKS Cluster with VPC using Terraform](https://vaibhavji.medium.com/create-aws-eks-cluster-with-vpc-using-terraform-c1ad9ebe73e2)
- [Turn Raspberry Pi into Your Own Cloud Server](https://medium.com/geeky-bawa/turn-raspberry-pi-into-a-cloud-server-e09db3ad79cd)
- [Turn Your RaspberryPi into a WiFi Router](https://vaibhavji.medium.com/turn-your-raspberrypi-into-a-wifi-router-5ade510601de)
- [Creating and Hosting a Personal Site on GitHub](https://medium.com/geeky-bawa/creating-and-hosting-a-personal-site-on-github-5062c40f94)

---

## Thank you for reading ❤️

If you found this useful, a few 👏🏻 claps help it reach other people learning system design. If you spot a mistake or know a better way to explain something, I'd genuinely love to hear it in the comments.

Happy coding ❤️
