# Wireframe Design Document — TEMPLATE

# PawPal Wireframe Design

**Author:** Piong Jia Jin
**Date:** 1 December 2026
**Scope:** UI/UX wireframe for the PawPal mobile app (MVP)

## 1. Design goal and target user

PawPal is crafted for everyday pet parents balancing busy work and personal schedules while caring for dogs, cats, and small pets. The primary goal is to provide a reassuring, calm, and delightful experience that transforms daily care rituals, medical tracking, and service discovery into stress-free interactions.

Rather than adopting a sterile, clinical medical aesthetic that can evoke anxiety around vet visits and pet illnesses, PawPal utilizes "warm minimalism." This approach combines soft, nurturing tones with uncluttered layouts and generous whitespace, making the interface approachable and emotionally grounding while ensuring swift, one-handed efficiency during hectic daily routines.

## 2. Visual identity

### 2.1 Color palette

Color Name	Hex Code	Usage
Warm Terracotta	#E57C58	Primary interactive elements, primary action buttons, active tab indicators, and progress highlights.
Chocolate Plum	#6B3A43	Secondary action buttons, headings, deep contrast text labels, and emphasis badges.
Soft Blush	#FCD9CC / #FDE8E1	Interactive chip backgrounds, card containers, form input surfaces, and subtle notification pills.
Warm Cream / Surface	#FFF9F6	Global page background surface and bottom navigation chrome, creating a soft, glare-free canvas.
Pure White	#FFFFFF	Elevated card surfaces, profile detail containers, and modal sheets for crisp visual separation.
These earthy, organic tones evoke warmth, comfort, and companionship, directly echoing the cozy association of pet fur, natural bedding, and calming home environments rather than harsh digital interfaces.

### 2.2 Typography

PawPal pairs two complementary typefaces to balance emotional warmth with high functional clarity:

Quicksand (Headings & Display): With its softly rounded terminals and friendly personality, Quicksand is used for screen titles, pet names, greeting headers, and primary CTA labels, reinforcing PawPal’s welcoming, approachable brand voice.
Nunito Sans (Body, Forms & Dense Data): A clear, highly legible sans-serif with open apertures and neutral proportions, used for body text, form field labels, time stamps, and dense medical logs (e.g., vaccine certificates, nutrition notes), ensuring effortless reading at small sizes.

### 2.3 Shape, spacing, and depth

Pill-shaped geometry: Buttons, input fields, tags, and category chips utilize fully rounded pill borders (round_full / border-radius: 9999px) to create an organic, friendly, and non-threatening aesthetic.
Card curvature: Content cards and elevated containers use generous radii between 16px and 32px (rounded-2xl to rounded-3xl), eliminating sharp angles.
Spacing rhythm & grid: Structured strictly around an 8-point spacing grid (8px, 16px, 24px, 32px), with standard screen edge padding anchored at 20px to maintain consistent breathing room across mobile viewports.
Depth & shadows: Depth is rendered through soft, tinted plum/terracotta diffusion (rgba(107, 58, 67, 0.08)) rather than harsh muddy black drop-shadows, maintaining a soft, radiant quality.
Touch target ergonomics: Every interactive target is built to a minimum dimension of 48×48px. This is essential for pet owners operating the app one-handed while holding a leash, managing pet food, or multi-tasking on the move.

## 3. Component system

Buttons (Primary, Secondary & Ghost):
Primary: Filled Warm Terracotta (#E57C58) pill with white text and a soft elevation shadow; darkens subtly on press.
Secondary: Filled Chocolate Plum (#6B3A43) pill with white text for secondary task workflows (e.g., "Medical Passport").
Ghost / Outlined: Transparent surface with a terracotta or blush border and text, used for draft saves, cancellation, and dismissive actions.
Pill Text Input Fields:
Resting: Soft blush background (#FDE8E1) with subtle placeholder text and rounded pill border.
Focused: Deepens border with a 2px terracotta focus ring (#E57C58), accompanied by an inline icon and an instant clear (✕) button.
Filter & Category Chips:
Unselected: Warm blush or container-low surface with dark plum iconography and label text.
Selected: Solid terracotta fill (#E57C58) or highlighted border with bold text and checkmark badge indicating active filtering.
Task Status Indicator Pills:
Visual status badges used across daily activity timelines:
Done: Mint green / warm sage pill with checkmark.
In Process: Warm amber / soft terracotta pill indicating active or current task.
Upcoming / Scheduled: Soft blush neutral pill indicating pending events later in the schedule.
Elevated White Cards:
Pure white background containers (#FFFFFF) with 20–24px padding, rounded corners (24px), and tinted plum elevation shadows, housing multi-pet cards, facility previews, and profile sections.
Wellness Progress Bars:
Dual-tone progress meters with a soft blush background track and a vibrant terracotta foreground fill, showing real-time completion percentages for daily hydration and walk distances.

## 4. Screen walkthrough

The wireframe (`stitch_pawpal_pet_care_wireframe/`) contains 15 screens. Group
them by user flow and describe what each screen lets the user do. Suggested
groups (adjust as you see fit):

| Flow | Screens | What the user can do |
|---|---|---|
| Onboarding & auth | welcome_to_pawpal, sign_in, sign_up, password_recovery | Explore core value propositions; select pet categories; authenticate via email/password or quick sign-in; register a new parent account; recover passwords through one-time verification. |
| Home & daily care | home_pet_daily_activities, edit_daily_activity | Switch between active pets; inspect the weekly calendar strip; view chronological daily care routines (feeding, walking, meds); open the task editor to reorder, add, or adjust daily schedule rituals. (Note: edit_daily_activity has a minor Stitch export title quirk labeling the header "Add Pet Profile", but functions as the daily task editor). |
| Pet profiles | pet_profile_management, add_new_pet, edit_pet_profile | View all registered pets in "My Furry Family"; inspect individual pet stats (weight, age, microchip ID, diet, vaccinations); onboard a new pet with constrained species (Dog, Cat, Other); edit existing pet details and manage ownership. |
| Schedule | pet_schedule_bookings, add_new_schedule_event | Browse monthly and weekly scheduled events filtered by pet; review appointments; tap the "+" action to schedule new events with category-first selection (Vaccination, Grooming, Vet Visit, Entertainment), date/time slots, reminders, and file attachments. |
| Explore (nearby services) | nearby_pet_services, pet_services_nearby_clinics, vet_clinic_directions | Discover local pet facilities using keyword search, category filters (Vet, Grooming, Boarding, Park), and proximity radius; toggle between interactive map view and curated list; inspect clinic details and preview turn-by-turn route directions. |

Design Decisions Behind Key Flows
Home Timeline: A vertical timeline layout is used on the home screen because daily pet routines are strictly chronological; parents need to glance at what is done and what is immediately next.
Calendar with Category Dots: The schedule view provides a monthly bird's-eye view marked with color-coded category dots so pet parents can quickly spot health versus grooming commitments without tapping into each day.
Dual Map & Card Explorer: The Explore flow couples an interactive visual map with expandable result cards so users can evaluate both geographic proximity and service amenities simultaneously.

## 5. Deliberate exclusions (MVP scope)

To maintain a lean, robust Minimum Viable Product aligned with product scope guidelines, the following features visible in high-fidelity exploration screens were deliberately excluded from the initial release:

Star Ratings & Public Review Counts: Eliminated from initial service listings to avoid premature crowd-sourced data requirements and moderation overhead; MVP focuses on basic verified location and contact information.
"Verified Partner" Badges: Excluded until formal business-verification operations and clinic partnership agreements are established.
Clinic Photo Galleries & Cover Photos: Service cards in MVP will display structured textual details and icon indicators rather than heavy hosted image assets to optimize data usage and maintain rapid load times.
In-App Booking ("Book Visit"): Replaced by direct click-to-call (tel:) and external clinic website links, deferring complex calendar synchronization, provider booking APIs, and payment processing.
Real-Time Turn-by-Turn GPS Navigation: Replaced with an intent trigger opening the user's native navigation app (Google Maps / Apple Maps), reducing battery drain and avoiding custom turn-by-turn routing engine complexity.
Push Notification Infrastructure: Notification copy in the wireframes is constrained in MVP to on-device local notifications rather than an external push messaging server.

## 6. Consistency with the build

The design language specified here is directly implemented in the Flutter application as documented in docs/STYLE.md. Color tokens are defined as static constants in the app theme (PawPalColors), typography maps directly to Google Fonts Quicksand and NunitoSans, and the persistent navigation architecture maps to an indexed 4-tab BottomNavigationBar (Home, Schedule, Service, Profile) maintaining parity across all core workflows.
