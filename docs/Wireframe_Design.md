# Wireframe Design Document — TEMPLATE

> **This is a fill-in template, not the final document.** Rename this file to
> `docs/Wireframe_Design.md` and replace every `[ ... ]` placeholder with your
> own writing. Write in your own words — the lecturer reads this to assess
> *your* contribution. You may look at `stitch_pawpal_pet_care_wireframe/warm_pet_care_companion/DESIGN.md`
> (Stitch's raw token export) and `docs/STYLE.md` for facts, but do not copy
> their sentences.
>
> Delete this blockquote before submitting the PR.

---

# PawPal Wireframe Design

**Author:** [your full name]
**Date:** [date]
**Scope:** [e.g. UI/UX wireframe for the PawPal mobile app (MVP)]

## 1. Design goal and target user

[2–4 sentences: who is this app for, and what feeling should the design give them?
Prompts: everyday pet parents managing dogs/cats; the design should feel warm and
reassuring but stay quick to use for busy people. Why does "warm minimalism" fit
a pet-care app better than, say, a clinical/medical look?]

## 2. Visual identity

### 2.1 Color palette

[Present the palette as a small table: color name, hex, where it is used.
Prompts: warm terracotta `#E57C58` for primary actions; chocolate plum `#6B3A43`
for secondary surfaces and text accents; soft blush `#FCD9CC` / `#FDE8E1` for
chips and input fields; cream `#FFF9F6` background. One or two sentences on
*why* these tones were chosen — comfort, warmth, pet-related associations.]

### 2.2 Typography

[Which two typefaces, and what jobs does each do?
Prompt: Quicksand (rounded, friendly) for headlines and pet names; Nunito Sans
(high legibility) for body text, labels, and dense info like vaccination logs.]

### 2.3 Shape, spacing, and depth

[Prompts: pill-shaped buttons/inputs/chips; large rounded corners (16–32px) on
cards; 8-point spacing rhythm; 20px screen margins; minimum 48px touch targets.
Soft plum-tinted shadows instead of harsh black ones. Why are big touch targets
important for a one-handed mobile app?]

## 3. Component system

[Pick 4–6 components and describe their states in your own words.
Prompts: primary / secondary / ghost buttons; pill text fields with focus ring;
filter chips (unselected vs selected); status pills for daily tasks
(Done / In Process / Upcoming / Scheduled / Later); white cards with soft
shadows; progress tracks for hydration and walk goals.]

## 4. Screen walkthrough

The wireframe (`stitch_pawpal_pet_care_wireframe/`) contains 15 screens. Group
them by user flow and describe what each screen lets the user do. Suggested
groups (adjust as you see fit):

| Flow | Screens | What the user can do |
|---|---|---|
| Onboarding & auth | welcome_to_pawpal, sign_in, sign_up, password_recovery | [fill in] |
| Home & daily care | home_pet_daily_activities, edit_daily_activity | [fill in] |
| Pet profiles | pet_profile_management, add_new_pet, edit_pet_profile | [fill in] |
| Schedule | pet_schedule_bookings, add_new_schedule_event | [fill in] |
| Explore (nearby services) | nearby_pet_services, pet_services_nearby_clinics, vet_clinic_directions | [fill in] |

[Add 1–3 sentences per flow explaining the design decisions — e.g. why the home
screen uses a timeline, why the schedule uses a month calendar with category
dots, why Explore has both a list and a map view.]

[Note for the writer: the `edit_daily_activity` export is mislabeled by Stitch —
its title bar says "Add Pet Profile" but the content is the daily-task editor.
Mention this as a known export quirk, or exclude that screen from the table.]

## 5. Deliberate exclusions (MVP scope)

[This section shows you read the requirements. List what appears in *some*
wireframe screens but was deliberately NOT kept for the MVP, and why.
Prompts: star ratings and review counts on service listings; "Verified" badges;
clinic cover photos (listings are text-based); "Book Visit" / online booking;
push-notification wording (MVP uses local notifications only); turn-by-turn GPS
navigation. Each exclusion should map to a reason in the SRS/AGENTS.md scope
rules.]

## 6. Consistency with the build

[One short paragraph: how the design system above is carried into the Flutter
app — reference `docs/STYLE.md` as the developer-facing version of this
document, and the bottom navigation structure (Home / Schedule / Service /
Profile).]

---

### Writing checklist before opening your PR

- [ ] Every `[ ... ]` placeholder replaced with your own sentences
- [ ] Template blockquote at the top deleted
- [ ] File renamed to `docs/Wireframe_Design.md`
- [ ] Read it out loud once — does it sound like you, or like a copy-paste?
- [ ] Screens referenced by their real folder names (so a reader can find them)
