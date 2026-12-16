import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/offline/offline_banner.dart';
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
import 'package:pawpal/features/profile/presentation/profile_screen.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/records/presentation/records_screen.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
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
            AddActivityScreen(args: state.extra as EditActivityArgs?),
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
            AppointmentFormScreen(appointment: state.extra as Appointment?),
      ),
      GoRoute(
        path: VaccinationFormScreen.path,
        builder: (context, state) =>
            VaccinationFormScreen(record: state.extra as VaccinationRecord?),
      ),
      GoRoute(
        path: AddPetScreen.path,
        builder: (context, state) => const AddPetScreen(),
      ),
      GoRoute(
        path: EditPetScreen.path,
        builder: (context, state) =>
            EditPetScreen(pet: state.extra as Pet),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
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
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Scheduler'),
          BottomNavigationBarItem(
              icon: Icon(Icons.pets_outlined),
              activeIcon: Icon(Icons.pets),
              label: 'Services'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),
    );
  }
}
