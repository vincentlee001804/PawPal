# PawPal

**Pet Care Scheduler & Nearby Pet Service Finder** — a pet-care management app.

PawPal helps pet owners manage pet profiles, care schedules, appointment and vaccination records, reminders, and discover nearby pet services. It is an organisational tool — never veterinary advice.

## Tech stack

| Area | Decision |
| :--- | :--- |
| Mobile app | Flutter (Android 8.0 / API 26 minimum) |
| Architecture | MVVM + Riverpod, with a repository layer |
| Backend | Supabase (Auth, PostgreSQL, Storage, RLS, Edge Functions) |
| Offline cache | SQLite via `sqflite` (read-only cache, 7-day expiry) |
| Maps | `flutter_map` + OpenStreetMap |
| Notifications | `flutter_local_notifications` (local only) |
| Web admin panel | React + Material UI |

## Repository

- `AGENTS.md` — guidance for AI agents and contributors (stack, hard rules, conventions)
- `docs/GitHub_Team_Workflow.md` — how the team branches, pushes, and merges

## Project documents (live — always check these before planning or building)

These are the **current, editable** versions. Do not export or copy them into the repo — if a doc seems stale, open the link; the Google Doc wins.

- **Project documents (Google Doc — one file, multiple tabs):** [link](https://docs.google.com/document/d/1F1fhjBVSFBGgjtLCCCVOLBaTorxRdQ68VoDtAsZHklw/edit?usp=sharing)
  - *Software Requirements & T…* tab — **the SRS (authoritative)**: fixed stack, FR-XXX / NFR-XXX requirements, MVP scope. Where any doc disagrees, the SRS wins.
  - *Final_20_Nov* tab — Project Concept & Planning Summary: concept, MOV, stakeholder and risk rationale, Gantt chart.
  - *ITPM Report* / *MAD Report* tabs — assignment reports.
- Assignment brief (lecturer): *MAD Group Assignment 2026* — in the team Google Drive.

When creating GitHub Issues or writing commit messages, reference the requirement IDs (FR-XXX-NN) from the SRS so work stays traceable.

## Team workflow

All changes go through a branch → pull request → squash merge by the maintainer. Direct pushes to `main` are blocked. See `docs/GitHub_Team_Workflow.md` for the full guide.
