# PawPal Style Guide

Design consistency rules for the PawPal Flutter app. The visual source of truth is the Stitch wireframe export in `stitch_pawpal_pet_care_wireframe/` (per-screen `screen.png` + `code.html`); the token definitions live in `stitch_pawpal_pet_care_wireframe/warm_pet_care_companion/DESIGN.md`. This file translates that system into buildable Flutter rules. When the wireframe and this file disagree, follow this file and flag the discrepancy to the team.

Design personality in one line: **warm minimalism** — soft, rounded, affectionate, but clutter-free and fast.

---

## 1. Color

Load fonts and map these once in a central `AppTheme`; never hardcode hex values in widgets.

| Token | Hex | Use |
|---|---|---|
| `primary` | `#E57C58` | Warm Terracotta Coral. Brand accent: icons, progress fills, selection rings, and decorative highlights. |
| `primaryStrong` | `#BF4F34` | Accessible Terracotta. Filled primary CTAs, selected chips, inline links, and white-text buttons (4.79:1 on white, 4.59:1 on cream). |
| `primaryPressed` | `#A8432A` | Pressed state of primary elements. |
| `secondary` | `#6B3A43` | Chocolate Plum. Secondary buttons (e.g. Log In), in-progress status panels, active nav pills, high-emphasis icons. |
| `tertiary` | `#FCD9CC` | Soft Blush Peach. Chip borders, unselected fills, subtle card tints, active bottom-nav pill (with `secondary` text/icon, 6.89:1). |
| `surfacePeach` | `#FDE8E1` | Inset form fields, pill track bases, section tints, sunken surfaces. |
| `surface` | `#FFF9F6` | App background. Warm milk cream — do not use pure white `#FFFFFF` as a screen background. |
| `surfaceCard` | `#FFFFFF` | Raised cards, sheets, dialogs. |
| `onSurface` | `#542B32` | Primary text and line glyphs. Dark Plum Brunette, not black. |
| `outline` | `#755E57` | Captions, placeholders, dividers, secondary text (5.76:1 on cream, 5.09:1 on peach). |
| `success` / `successStrong` / `successContainer` | `#6DA073` / `#3E7344` / `#E3EFE3` | Done / completed / open-now states. Use `successStrong` for status-pill text (4.74:1). |
| `warning` / `warningStrong` / `warningContainer` | `#EBA846` / `#8A5A10` / `#FBF0DC` | Attention, upcoming, skipped tasks. Use `warningStrong` for pill text (5.24:1). |
| `error` / `errorStrong` / `errorContainer` | `#D65A5A` / `#A83838` / `#FFDFDD` | Destructive actions, missed tasks, validation errors. Use `errorStrong` for destructive buttons and pill text (5.13:1 on container). |
| `focusRing` | `#E57C58` at 2px | Text field focus glow: `0 0 0 2px`. |

Dark mode (approved SRS amendment; ships as a Profile → Appearance setting):
widgets never read `AppColors` directly — they read the theme-resolved
`AppThemeColors` extension via `context.appColors`
(`lib/core/theme/app_theme.dart`), which is `AppThemeColors.light` under the
light theme and `AppThemeColors.dark` under the dark theme. The dark palette
keeps the warm brand hues on deep plum-brown surfaces:

| Token | Dark hex | Notes |
|---|---|---|
| `primary` | `#F2997A` | Decorative terracotta accent. |
| `primaryStrong` | `#EF9A7B` | Button/link fill; dark text `#4A1F10` on it is 6.4:1, on the dark surface 7.8:1. |
| `secondary` | `#C9A2A9` | Lightened plum — icon/emphasis colour (6:1 on cards, 5.4:1 on the background). |
| `tertiary` | `#6E4A53` | Muted blush: chip borders, banner fills, active nav pill. Text on it uses `onSurface`. |
| `surfacePeach` | `#2E1B21` | Sunken/inset surfaces (form fields) — the step between background and cards. |
| `surface` | `#1F1014` | App background — deep warm near-black plum so cards read as lighter steps above it. |
| `surfaceCard` | `#40262F` | Raised cards, sheets, dialogs — lightest surface step (1.35:1 vs background). |
| `onSurface` | `#F6E8E4` | Warm off-white text (>12:1 on surfaces). |
| `outline` | `#E5D2CC` | Captions, placeholders, secondary text (12.8:1) — muted warm hues read dimmer than neutral grays, so this sits well above the WCAG floor. |
| `outlineVariant` | `#5E434D` | Borders and dividers (1.8:1 on cards — visible without glowing). |
| `petAccents` (dark) | `#E88A66` / `#8BB492` / `#B08590` / `#E0A94F` / `#D48FA0` | Higher-luminance pet hues for dark cards. |

Dark shadows: card/compact shadows are empty (`[]`); depth comes from tonal
contrast (§4). The FAB keeps a soft terracotta glow. The Explore map uses the
OSMF standard tiles in both themes; dark mode applies flutter_map's invert +
hue-rotate matrix per tile (`darkModeTileBuilder`) because CARTO's dark
basemap now requires an API key — a keyed production provider (CARTO/
MapTiler) is still the pre-release todo (SRS §12).

> **Contrast note (WCAG AA):** the original Stitch wireframe used `#E57C58` with white text (2.85:1) and light status colors on pastel fills (<3:1). `AppColors` keeps those hues for decoration but adds `primaryStrong` and `*Strong` status foregrounds so text and interactive controls meet the 4.5:1 minimum. The same rule governs `AppDarkColors`; `test/theme_controller_test.dart` smoke-tests the key pairs.

## 2. Typography

Fonts via the `google_fonts` package: **Quicksand** for headlines, **Nunito Sans** for everything else. English only.

| Style | Font | Size / Weight / Line height | Use |
|---|---|---|---|
| `headlineLarge` | Quicksand Bold | 28 / 700 / 36 | Screen titles, hero greetings ("Good morning, Sarah!") |
| `headlineMedium` | Quicksand SemiBold | 20 / 600 / 28 | Section headers, card titles |
| `headlineSmall` | Quicksand SemiBold | 18 / 600 / 24 | Sub-section headers, pet names on cards |
| `bodyLarge` | Nunito Sans Regular | 16 / 400 / 24 | Primary body text, form labels |
| `bodyMedium` | Nunito Sans Regular | 14 / 400 / 20 | Secondary text, metadata, list content |
| `bodySmall` | Nunito Sans Regular | 12 / 400 / 18 | Captions, helper text, timestamps |
| `labelLarge` | Nunito Sans Bold | 14 / 700 / 20 | Button text, chip text, tab labels |
| `labelMedium` | Nunito Sans Bold | 12 / 700 / 16 | Badges, status pills, counters |

Rules: keep body line height at 1.4–1.5; never use Quicksand for body copy; never use black — `onSurface` is the darkest text color.

## 3. Shape & layout

8-point spacing rhythm. Widgets compose from these values only:

- **Screen margins:** 20px horizontal on phones, 24px on tablets.
- **Card padding:** 24px open cards; 16px compact tiles.
- **Module separation:** 32px between distinct blocks; 8–16px within a group; 4px for tightly coupled label/value pairs.
- **Radii (two families — STYLE.md §5 rule):** *controls* (fixed height ≤ ~56dp: chips, buttons, single-line fields, pills, segmented control) are stadium, i.e. radius = height/2. *Containers* use fixed tiers — 16 compact cards/tiles, 24 large panels, 28 sheets/dialogs. **Multi-line inputs are containers, not controls**: a stadium notes field reads as a bloated capsule, so notes use the 16 tier (`AppTheme.notesInputDecoration`). Tokens live in `AppRadii` / `AppTheme.notesInputDecoration` (`lib/core/theme/app_theme.dart`).
- **Touch targets:** minimum 48×48dp for every tappable element (buttons are 52dp tall, chips 36dp but padded to 48dp hit area).

## 4. Elevation

No harsh black shadows — depth comes from tinted ambient shadows and tonal contrast first.

```dart
// Standard raised card
boxShadow: [
  BoxShadow(color: Color(0x146B3A43), blurRadius: 24, offset: Offset(0, 8)),  // 0 8px 24px -4px rgba(107,58,67,.08)
  BoxShadow(color: Color(0x0A6B3A43), blurRadius: 6, offset: Offset(0, 2)),   // 0 2px 6px rgba(107,58,67,.04)
]

// Inset form field
boxShadow: [
  BoxShadow(color: Color(0x10543232), blurRadius: 4, offset: Offset(0, 2), inset-like via border), // inset 0 2px 4px rgba(84,43,50,.06)
]

// FAB / primary floating action
boxShadow: [
  BoxShadow(color: Color(0x47E57C58), blurRadius: 20, offset: Offset(0, 8)),   // 0 8px 20px rgba(229,124,88,.28)
]
```

Prefer tonal layering where possible: white `#FFFFFF` on peach `#FDE8E1` on cream `#FFF9F6`. Fewer shadow layers = better performance on the 2 GB target device (see §7).

## 5. Components

| Component | Spec |
|---|---|
| **Primary button** | Pill, fill `#BF4F34` (`primaryStrong`), white `labelLarge` text, height 52dp. Pressed: `#A8432A` + brief `scale(0.98)` (150ms). |
| **Secondary button** | Pill, fill `#6B3A43`, white text (e.g. Log In, Medical Passport & Records). |
| **Ghost button** | Pill, fill `#FCD9CC`, text `#6B3A43` (e.g. "I already have an account", Edit Schedule). |
| **Text field** | Pill, height 52dp, fill `#FDE8E1` on white cards (or `rgba(255,255,255,0.15)` on plum screens like Sign Up), leading circular outline icon, focus ring 2px `#E57C58`. Placeholders in `outline`. |
| **Filter chip** | Pill, 36dp, 1.5px border `#FCD9CC`. Unselected: white bg, `#542B32` text. Selected: `#BF4F34` bg, white text, optional leading paw dot. |
| **Status pill** | Small rounded pill with icon + label. Done → `successStrong` on `successContainer`; Up Next (Home's next pending task today, on the plum highlight card) → `secondary` on `tertiary`; Past due (pending task whose due time has passed) → `warningStrong` on `warningContainer`; Upcoming/Scheduled → `secondary` on `tertiary`; Later → neutral peach. |
| **Card** | White, radius 32, padding 24, soft pillow shadow (§4). Optional notched tab / overlapping circular badge for pet avatars. |
| **Progress track** | Pill track `#FDE8E1`, 12dp high, fill coral gradient (e.g. `#E57C58` → `#F09A7C`) for hydration/feeding; plum `#6B3A43` for walk goal. |
| **Checkbox / radio** | Checkbox: rounded square (radius 8), checked fill `#E57C58`, white tick. Radio: concentric circles, active inner dot `#E57C58`. |
| **Bottom navigation** | 4 tabs — Home, Schedule, Service, Profile. Active tab: `#E57C58` icon + label; inactive: `outline`. |
| **Segmented control** | Pill container `#FDE8E1`, selected segment `#E57C58` or `#6B3A43` with white text (pet species selectors, kg/lbs, List/Map). |

## 6. Screen patterns

- **App bar:** minimal — back arrow (circle, `tertiary` fill), screen title in `headlineMedium`, optional notification/profile icon. No heavy app bars; content-first. The four root tabs (Home/Scheduler/Services/Profile) do not hand-roll this: they use `PawPalScaffold` (`lib/core/widgets/pawpal_scaffold.dart`), which owns the themed AppBar and the standard content inset — 20px side margins, 8px below the app bar (the M3 AppBar already adds breathing room under the title). Scroll views inside the body must not repeat these insets. Sub-screens reached by navigation keep their own AppBar with a back arrow.
- **Home:** greeting + paw emoji accent, horizontal pet switcher chips, week date strip (selected day = plum pill), vertical timeline with time rail.
- **Forms:** one field per row, section cards (Identity / Growth & Health / Care & Medical), sticky primary CTA at bottom, Cancel as ghost/danger text beside it.
- **Explore list:** location pill top-left (Sarawak town), List/Map segmented toggle top-right, category chip row, text-based service cards — name, category tag, open-hours pill, address, distance, call/chat/directions actions. No images on listings (§8).

## 7. Motion & performance (hardware-limitations constraint)

- Keep animations short and functional: 150ms press scale, simple fades/slides. No hero animations, parallax, or continuous animations.
- No lottie/rive; prefer static paw icons and emoji accents already in the wireframes.
- Load map resources only when the Explore map view opens; use thumbnails and pagination for long lists; compress pet photos before upload.
- Record device model, Android version, RAM and network when measuring the 8s cold-start / 3s navigation targets.

## 8. MVP scope guardrails (from the SRS — do not style these in)

These appear in the wireframes but are **out of MVP scope**; do not build or style them:

- No star ratings, review counts, or "Verified" badges on Explore listings (the `pet_services_nearby_clinics` map screen shows these — do not copy it; `nearby_pet_services` list view is the compliant reference).
- No clinic cover photos or galleries on listings — text-based only.
- No "Book Visit" / online booking UI — appointment records only.
- No push-notification styling or copy implying SMS/push delivery ("PawAlert™ Smart Push") — local notifications only.
- No turn-by-turn GPS navigation screen — static route preview at most.
- No multilingual text. (Dark mode ships via Profile → Appearance; it was approved as an SRS amendment — see §1.)
- Location is Sarawak towns/cities only (Kuching, etc.) — never free-text, never foreign defaults like "Sunnyvale, CA".

## 9. Quick do / don't

| Do | Don't |
|---|---|
| Use cream `#FFF9F6` screen backgrounds | Pure white full-screen backgrounds |
| Pill-radius buttons, inputs, chips | Sharp or slightly-rounded corners on interactive elements |
| Plum `#542B32` as darkest text | Pure black text |
| Tonal layering + soft plum shadows | Hard grey/black drop shadows |
| Quicksand only for headlines | Quicksand for body or labels |
| 48dp minimum touch targets | Small icon-only hit areas |
| Copy scope guardrails in §8 | Replicate every element of every wireframe screen blindly |

---

*Sources: `stitch_pawpal_pet_care_wireframe/warm_pet_care_companion/DESIGN.md` (tokens), per-screen `code.html` (component specs), AGENTS.md hard rules (§7–8). Update this file when the team agrees on a design change.*
