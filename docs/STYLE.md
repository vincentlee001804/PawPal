# PawPal Style Guide

Design consistency rules for the PawPal Flutter app. The visual source of truth is the Stitch wireframe export in `stitch_pawpal_pet_care_wireframe/` (per-screen `screen.png` + `code.html`); the token definitions live in `stitch_pawpal_pet_care_wireframe/warm_pet_care_companion/DESIGN.md`. This file translates that system into buildable Flutter rules. When the wireframe and this file disagree, follow this file and flag the discrepancy to the team.

Design personality in one line: **warm minimalism** — soft, rounded, affectionate, but clutter-free and fast.

---

## 1. Color

Load fonts and map these once in a central `AppTheme`; never hardcode hex values in widgets.

| Token | Hex | Use |
|---|---|---|
| `primary` | `#E57C58` | Warm Terracotta Coral. Primary CTAs, active chips/tabs, selected states, toggles, progress fills. |
| `primaryDark` | `#D06744` | Pressed/hover state of primary elements. |
| `secondary` | `#6B3A43` | Chocolate Plum. Secondary buttons (e.g. Log In), in-progress status panels, high-emphasis icons on light surfaces. |
| `tertiary` | `#FCD9CC` | Soft Blush Peach. Chip borders, chip unselected fills, subtle card tints, active category tab pills. |
| `surfacePeach` | `#FDE8E1` | Inset form fields, pill track bases, section tints, sunken surfaces. |
| `surface` | `#FFF9F6` | App background. Warm milk cream — do not use pure white `#FFFFFF` as a screen background. |
| `surfaceCard` | `#FFFFFF` | Raised cards, sheets, dialogs. |
| `onSurface` | `#542B32` | Primary text and line glyphs. Dark Plum Brunette, not black. |
| `outline` | `#89726B` | Captions, placeholders, dividers, secondary text (use at 60–70% opacity of `onSurface` for hints). |
| `success` | `#6DA073` | Done / completed / open-now states. |
| `warning` | `#EBA846` | Attention, upcoming, resend timers. |
| `error` | `#D65A5A` | Destructive actions (Remove Pet Profile), validation errors. Error container `#FFEBEE`-style tint: `#FFDFDD`. |
| `focusRing` | `#E57C58` at 2px | Text field focus glow: `0 0 0 2px`. |

Dark mode: out of MVP scope — build light only.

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
| **Primary button** | Pill, fill `#E57C58`, white `labelLarge` text, height 52dp. Pressed: `#D06744` + brief `scale(0.98)` (150ms). |
| **Secondary button** | Pill, fill `#6B3A43`, white text (e.g. Log In, Medical Passport & Records). |
| **Ghost button** | Pill, fill `#FCD9CC`, text `#6B3A43` (e.g. "I already have an account", Edit Schedule). |
| **Text field** | Pill, height 52dp, fill `#FDE8E1` on white cards (or `rgba(255,255,255,0.15)` on plum screens like Sign Up), leading circular outline icon, focus ring 2px `#E57C58`. Placeholders in `outline`. |
| **Filter chip** | Pill, 36dp, 1.5px border `#FCD9CC`. Unselected: white bg, `#542B32` text. Selected: `#E57C58` bg, white text, optional leading paw dot. |
| **Status pill** | Small rounded pill, `labelMedium`. Done → `success` tint; In Process → `secondary` fill, white text; Upcoming/Scheduled → `tertiary` fill, `secondary` text; Later → neutral peach. |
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
- No dark theme, no multilingual text.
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
