import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/offline/offline_banner.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/presentation/password_recovery_screen.dart';
import 'package:pawpal/features/auth/presentation/sign_in_screen.dart';
import 'package:pawpal/features/auth/presentation/sign_up_screen.dart';
import 'package:pawpal/features/auth/presentation/welcome_screen.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/presentation/explore_screen.dart';
import 'package:pawpal/features/home/presentation/home_screen.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/add_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/pet_detail_screen.dart';
import 'package:pawpal/features/profile/presentation/profile_screen.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/records/presentation/records_screen.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart' show CareActivity;
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/schedule_screen.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// App routing. Auth routes are top-level; tab destinations live in a
/// [StatefulShellRoute] (FR-DASH-02: Home / Scheduler / Services / Profile).
///
/// The session gate (FR-AUTH-04) redirects signed-out users to /welcome and
/// signed-in users away from auth routes. In dev mode (no --dart-define) the
/// gate is open so the app and tests run without a backend.
abstract final class AppRouter {
  static final rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _authRefresh = _AuthRefresh();

  static final _authRoutes = [
    WelcomeScreen.path,
    SignInScreen.path,
    SignUpScreen.path,
    PasswordRecoveryScreen.path,
  ];

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    refreshListenable: _authRefresh,
    initialLocation: HomeScreen.path,
    redirect: (context, state) {
      if (!AppConfig.hasSupabase) return null; // dev mode
      final signedIn = _authRefresh.currentSession != null;
      final onAuthRoute = _authRoutes.contains(state.matchedLocation);
      if (!signedIn && !onAuthRoute) return WelcomeScreen.path;
      if (signedIn && onAuthRoute) return HomeScreen.path;
      return null;
    },
    routes: [
      GoRoute(
        path: WelcomeScreen.path,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: SignInScreen.path,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: SignUpScreen.path,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: PasswordRecoveryScreen.path,
        builder: (context, state) => const PasswordRecoveryScreen(),
      ),
      GoRoute(
        path: AddActivityScreen.path,
        builder: (context, state) =>
            AddActivityScreen(args: _editArgsFromExtra(state.extra)),
      ),
      GoRoute(
        path: NotificationHistoryScreen.path,
        builder: (context, state) => const NotificationHistoryScreen(),
      ),
      GoRoute(
        path: RecordsScreen.path,
        builder: (context, state) => const RecordsScreen(),
      ),
      GoRoute(
        path: AppointmentFormScreen.path,
        builder: (context, state) =>
            AppointmentFormScreen(appointment: _appointmentFromExtra(state.extra)),
      ),
      GoRoute(
        path: VaccinationFormScreen.path,
        builder: (context, state) => VaccinationFormScreen(
          record: _vaccinationFromExtra(state.extra),
          initialPetId: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: AddPetScreen.path,
        builder: (context, state) => const AddPetScreen(),
      ),
      GoRoute(
        path: EditPetScreen.path,
        builder: (context, state) {
          final pet = _petFromExtra(state.extra);
          if (pet == null) {
            return const _MissingRouteDataScreen(title: 'Edit Pet');
          }
          return EditPetScreen(pet: pet);
        },
      ),
      GoRoute(
        path: '${PetDetailScreen.path}/:petId',
        builder: (context, state) => PetDetailScreen(
          petId: state.pathParameters['petId']!,
          initialPet: _petFromExtra(state.extra),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            PawPalShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: HomeScreen.path,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: ScheduleScreen.path,
                builder: (context, state) => const ScheduleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: ExploreScreen.path,
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: ProfileScreen.path,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  /// Used by the notification service to land inside the app (FR-NOT-09).
  static void openSchedule(BuildContext context) =>
      GoRouter.of(context).go(ScheduleScreen.path);
}

/// go_router JSON-encodes route `extra` on state round-trips, turning model
/// objects into `Map<String, dynamic>` in release builds. Parse both forms so
/// routes never fail an unchecked `as Model?` cast with a grey error page.
Map<String, dynamic>? _stringMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

Pet? _petFromExtra(Object? extra) {
  if (extra is Pet) return extra;
  final map = _stringMap(extra);
  if (map == null) return null;
  try {
    return Pet.fromJson(map);
  } catch (_) {
    return null;
  }
}

Appointment? _appointmentFromExtra(Object? extra) {
  if (extra is Appointment) return extra;
  final map = _stringMap(extra);
  if (map == null) return null;
  try {
    return Appointment.fromJson(map);
  } catch (_) {
    return null;
  }
}

VaccinationRecord? _vaccinationFromExtra(Object? extra) {
  if (extra is VaccinationRecord) return extra;
  final map = _stringMap(extra);
  if (map == null) return null;
  try {
    return VaccinationRecord.fromJson(map);
  } catch (_) {
    return null;
  }
}

EditActivityArgs? _editArgsFromExtra(Object? extra) {
  if (extra is EditActivityArgs) return extra;
  final map = _stringMap(extra);
  final activity = map == null ? null : _careActivityFromMap(map['activity']);
  if (activity == null) return null;
  final pivotRaw = map!['pivotDueAt'];
  final pivot = pivotRaw is String
      ? DateTime.tryParse(pivotRaw)
      : (pivotRaw is DateTime ? pivotRaw : null);
  return EditActivityArgs(activity: activity, pivotDueAt: pivot);
}

CareActivity? _careActivityFromMap(Object? value) {
  final map = _stringMap(value);
  if (map == null) return null;
  try {
    return CareActivity.fromJson(map);
  } catch (_) {
    return null;
  }
}

class _MissingRouteDataScreen extends StatelessWidget {
  const _MissingRouteDataScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Details could not be loaded. Please go back and try again.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                if (context.canPop()) context.pop();
              },
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bridges the Supabase auth stream into go_router's [refreshListenable].
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh() {
    if (AppConfig.hasSupabase) {
      final auth = Supabase.instance.client.auth;
      _session = auth.currentSession;
      _sub = auth.onAuthStateChange.listen((event) {
        _session = event.session;
        notifyListeners();
      });
    }
  }

  Session? _session;
  Session? get currentSession => _session;
  StreamSubscription<AuthState>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// Scaffold with the four-tab bottom navigation (docs/STYLE.md §5,
/// labels per FR-DASH-02) and the offline indicator (FR-DASH-05).
class PawPalShell extends ConsumerWidget {
  const PawPalShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTabTap(WidgetRef ref, int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
    // FR-OFF-06: refresh the tab's data on entry so edits made on
    // other screens (or connectivity returning) show without a
    // manual pull-to-refresh.
    switch (index) {
      case 0 || 1:
        ref.invalidate(scheduleControllerProvider);
      case 2:
        ref.invalidate(servicesListProvider);
      case 3:
        ref.invalidate(petsListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(sessionMaintenanceProvider);
    const tabs = [
      (label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home),
      (
        label: 'Schedule',
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month,
      ),
      (
        label: 'Service',
        icon: Icons.medical_services_outlined,
        activeIcon: Icons.medical_services,
      ),
      (label: 'Profile', icon: Icons.person_outline, activeIcon: Icons.person),
    ];
    final current = navigationShell.currentIndex;

    return Scaffold(
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.appColors.surfaceCard,
          boxShadow: [
            BoxShadow(
              color: context.appColors.outlineVariant.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: current == i,
                      button: true,
                      label: tabs[i].label,
                      child: InkWell(
                        onTap: () => _onTabTap(ref, i),
                        borderRadius: BorderRadius.circular(9999),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: current == i
                                ? context.appColors.tertiary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                current == i
                                    ? tabs[i].activeIcon
                                    : tabs[i].icon,
                                size: 22,
                                color: current == i
                                    ? Theme.of(context).colorScheme.onSurface
                                    : context.appColors.outline,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tabs[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: current == i
                                          ? Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                          : context.appColors.outline,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
