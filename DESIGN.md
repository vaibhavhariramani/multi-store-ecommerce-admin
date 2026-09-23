# Local Bazaar — Design System

The reference for how this admin panel looks and behaves. It describes
what is **actually implemented**, not an aspiration: every token here
exists in code, and where a section says "not done yet" it means exactly
that.

Tokens live in `lib/themes/` (`tokens.dart`, `colors.dart`,
`app_theme.dart`). Shared components live in
`lib/app/widgets/components/`. Use them instead of hardcoding values.

---

## 1. Principles

1. **Hierarchy comes from surfaces, not shadows.** A card is visible
   because it sits on a canvas, not because it casts a shadow. One
   shadow exists (`AppSurfaces.overlayShadow`) and it is for things that
   genuinely float: menus, popovers, dialogs.
2. **Colour carries meaning.** Green means good, red means a problem,
   amber means attention. If a colour is not saying one of those things,
   it should not be there. Decorative per-card tints are the single
   easiest way to make a dashboard look generic.
3. **Type carries rank.** Size and weight separate a page title from a
   section from a value. Reach for the type scale before reaching for
   colour.
4. **Numbers are the point.** In an operations panel, the figure is the
   content. It should be the largest, heaviest thing in its card.
5. **Say the real thing.** No fabricated metrics, no placeholder revenue,
   no "0%" standing in for "we don't know yet". Omit instead.

---

## 2. Colour

### Brand
| Role | Value | Notes |
|---|---|---|
| `primaryColor` | `#48BF91` | The one accent. Used for primary actions and the active nav state. |

### Surfaces — `AppSurfaces`
| Token | Light | Dark | Use |
|---|---|---|---|
| `canvas` | `#F7F7F5` | `#121212` | The page behind everything (`scaffoldBackgroundColor`). |
| `surface` | `#FFFFFF` | `#1A1A1A` | Cards, panels, sidebar, table bodies. |
| `elevated` | `#FFFFFF` | `#222222` | Menus, dialogs — pair with `overlayShadow`. |
| `border` | `#E6E5E0` | `#2E2E2E` | Default hairline. |
| `borderStrong` | `#D2D1CA` | — | Hover/focus on an interactive surface. |

Dark mode is a designed palette of tinted near-blacks, not an inversion.
A pure-black canvas under near-black cards has the same "no separation"
problem white-on-white had.

### Semantic — `AppSemanticColors`
`success` / `warning` / `danger` / `info` / `neutral`, each with a `*Bg`
companion for chips and banners.

**Do not** give each metric its own colour. **Do** colour a number when
the number *is* the alert (unactioned orders, low stock).

---

## 3. Typography — `AppText`

Poppins throughout. One family, hierarchy from size and weight.

| Role | Size / Weight | Use |
|---|---|---|
| `pageTitle` | 26 / 700 | One per screen. |
| `sectionTitle` | 17 / 600 | Section headers within a page. |
| `cardTitle` | 14 / 600 | Card and panel headers. |
| `body` | 14 / 400 | Default text. |
| `bodySmall` | 12.5 / 400 | Secondary text. |
| `caption` | 11.5 / 400 | Timestamps, footnotes, help text. |
| `eyebrow` | 10.5 / 600, +1.4 tracking, uppercase | Above a page title. The **only** place uppercase is used. |
| `metricLabel` | 12.5 / 500 | The label above a metric. |
| `metricValue` | 30 / 700, tabular figures | Dashboard numbers. Tabular so a column of values doesn't jitter as digits change. |

---

## 4. Spacing & radius

`AppSpacing`: `xs 4 · sm 8 · md 12 · lg 16 · xl 24 · xxl 32`
`AppRadius`: `sm 8 · md 12 · lg 16 · pill 999`

Cards use `lg`. Inputs, nav tiles and small controls use `sm`–`md`.
`pill` is for chips and badges, not buttons.

---

## 5. Components

### MetricCard — `lib/app/widgets/components/metric_card.dart`
Label, value, optional delta, optional sparkline.

- `deltaPercent` is **null** when there is nothing to compare against —
  the footer then shows a footnote instead of a fake 0%.
- `higherIsBetter: false` flips the delta colouring, so "low stock went
  up" is red rather than green.
- `emphasis` colours the value when the metric itself is the alert.
- `MetricCardSkeleton` matches its padding and line heights so the row
  does not reflow when data lands.

### Buttons
`AnimatedSubmitButton` is the primary action. Its loading spinner uses
the button's foreground colour — drawing it in `primaryColor` on a
`primaryColor` button made in-flight saves look like nothing happened.

### Inputs
Labels are real labels, not placeholders — both for screen readers and
because the E2E suites resolve fields by label. Filled surface, hairline
border, `primaryColor` focus ring at 1.6px.

Prefer a dropdown over free text for any value that should be consistent
across records. Product **category** and **currency** are dropdowns for
this reason; category keeps an explicit "add a new category" escape
hatch so the list stays open-ended.

---

## 6. App shell

Provided by the `flutter_dashboard` package (2.0.1), configured in
`lib/configurations/app_configs.dart`.

- **Sidebar**: `surface` against the `canvas` content area. Active item
  is a `primaryColor` tint at 12% with full-strength `primaryColor`
  text. Tiles are `AppRadius.sm` with tight 4pt list spacing — one list,
  not a column of floating buttons.
- **Sidebar header** (`lib/app/widgets/drawer_header.dart`): brand mark
  plus the signed-in role and name. The panel is role-scoped, so "who am
  I right now" belongs where it is always visible.
- **Top bar**: flat (`elevation: 0`). Depth comes from the surface, not
  a shadow.

### Known constraint: nav grouping
The brief's grouped navigation (CATALOG / SALES / OPERATIONS) is **not
implemented**, deliberately. Role-based nav filtering in
`flutter_dashboard`'s `nav_service.dart` matches on **top-level item
titles only**. Nesting items under group parents would either blank the
sidebar for every role, or leave sub-items unfiltered so a Shop Admin
could see Merchants. Grouping needs the filtering to become
group-aware first.

---

## 7. States

- **Loading** — skeletons shaped like the finished content. Spinners
  only inside buttons.
- **Empty** — say what goes here and offer the action that fills it.
  Never "No data available".
- **Error** — plain language, and a way forward. Never a raw Firebase
  exception.

---

## 8. Motion

Durations 180–250ms for interaction feedback, ~400ms for content
entering. `Curves.easeOutCubic` throughout.

Animate `transform` and `opacity`. Hover lifts a card ~4px; press scales
~0.98. Motion communicates state — it is not decoration.

---

## 9. Responsive

Metric grid reflows 4 / 3 / 2 / 1 at 1180 / 860 / 560 px. Layouts are
chosen per breakpoint rather than scaled down.

Tables are **not yet responsive** — see below.

---

## 10. Not done yet

Honest backlog, roughly in priority order:

1. **Data tables** — the largest remaining gap. No shared table
   component; each screen builds its own.
2. **Products / Orders / Customers screens** — still on the old look.
3. **Markets admin screen** — nothing in the panel can create a
   `Regions` document, so new markets require `scripts/seed-regions.mjs`
   and a service-account key.
4. **Dialogs and forms** beyond the product form.
5. **Global search / command palette** — not started.
6. **Dark theme** — tokens exist and the canvas/surface split is wired
   up, but individual screens have not been checked in dark mode.
7. **Keyboard focus states** — not audited.
