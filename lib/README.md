# lib/ — PawPal Flutter app

MVVM + Riverpod, with a repository/data-access layer (per AGENTS.md tech stack).

## Structure

```
lib/
  main.dart            # bootstrap only (ProviderScope, future Supabase.init)
  app.dart             # MaterialApp.router + theme
  core/                # shared, feature-agnostic: theme, router, constants
    theme/app_theme.dart   # design tokens from docs/STYLE.md — use these, never hardcode hex
    router/app_router.dart # go_router shell (4 tabs) + PawPalShell
  features/            # one folder per feature area; each owns its MVVM layers
    home/presentation/       # placeholder — daily activities dashboard
    schedule/presentation/   # placeholder — calendar, bookings, reminders
    explore/presentation/    # placeholder — nearby services (text listings only)
    profile/presentation/    # placeholder — pet profiles, account
```

## Conventions

- Each feature area keeps layers together: `presentation/` (Views/ViewModels),
  `data/` (repositories, DTOs), `domain/` (entities) as the feature grows.
- Riverpod: ViewModels as `Notifier`/`AsyncNotifier` classes; expose providers
  next to the ViewModel. Views stay dumb and read providers via `ConsumerWidget`.
- Design: import `AppColors`/`AppTheme` tokens. Pill buttons/inputs, 52dp CTA
  height, 32-radius cards are already themed — don't restyle per screen.
- Scope: check AGENTS.md hard rules before adding a screen. Ratings, booking,
  push wording, Google Maps are out of MVP no matter how easy they look.
- Requirement traceability: reference FR/NFR IDs in comments and commit messages.

## Offline reads (FR-OFF-01..08, SRS §9.1)

Repositories own the online/offline decision — never the Views:

1. Check `isOfflineProvider` / catch network errors.
2. Online → fetch from Supabase, then `offlineCacheProvider.put(...)` per entity.
3. Offline → read unexpired cache only; UI shows `OfflineBanner` and blocks
   create/edit/delete with a clear message (offline is read-only, FR-OFF-02).
4. When connectivity returns, refresh the relevant entities (FR-OFF-05);
   pull-to-refresh does the same on demand.
5. Pass the signed-in user's id as `accountId` — never a hardcoded value
   (account-scoped cache, FR-OFF-07). On account deletion call
   `clearAccount(userId)` (FR-OFF-08).
6. Cache hits may be marked stale (`CachedItem.isStale` / aged but unexpired)
   — visually distinguish them per FR-DASH-06.
