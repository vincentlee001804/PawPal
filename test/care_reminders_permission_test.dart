import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/presentation/widgets/profile_settings_section.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class _TestRemindersController extends RemindersEnabledController {
  bool osGranted;
  int cancelCalls = 0;
  int resyncCalls = 0;

  _TestRemindersController({required this.osGranted});

  @override
  Future<bool> osNotificationsGranted() async => osGranted;

  @override
  Future<void> cancelAllAlarms() async {
    cancelCalls++;
  }

  @override
  Future<void> resyncAlarms() async {
    resyncCalls++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(_TestRemindersController, ProviderContainer)> make({
    required bool osGranted,
    Map<String, Object> initialPrefs = const {},
  }) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(initialPrefs);
    late _TestRemindersController ctrl;
    final container = ProviderContainer(overrides: [
      supabaseClientProvider.overrideWithValue(null),
      isOfflineProvider.overrideWithValue(false),
      remindersEnabledProvider.overrideWith(() {
        ctrl = _TestRemindersController(osGranted: osGranted);
        return ctrl;
      }),
    ]);
    addTearDown(container.dispose);
    await container.read(remindersEnabledProvider.future);
    return (ctrl, container);
  }

  test('Default preference true WITHOUT OS notification permission shows OFF (Kah Xuan bug 1)', () async {
    final (_, container) = await make(osGranted: false);
    expect(container.read(remindersEnabledProvider).value, isFalse);
  });

  test('OS permission granted with default preference shows ON; explicit pref false shows OFF', () async {
    final (_, c1) = await make(osGranted: true);
    expect(c1.read(remindersEnabledProvider).value, isTrue);

    final (_, c2) = await make(
        osGranted: true, initialPrefs: {'reminders_enabled': false});
    expect(c2.read(remindersEnabledProvider).value, isFalse);
  });

  test('setEnabled(true) with denied OS permission never turns switch ON and persists false', () async {
    final (ctrl, container) = await make(osGranted: false);
    await ctrl.setEnabled(true);
    expect(container.read(remindersEnabledProvider).value, isFalse);
    expect(ctrl.cancelCalls, greaterThan(0));
    expect(ctrl.resyncCalls, 0);

    expect(await SharedPreferencesAsync().getBool('reminders_enabled'), isFalse);
  });

  test('User revokes permission in Settings then resumes -> switch flips OFF', () async {
    final (ctrl, container) = await make(osGranted: true);
    expect(container.read(remindersEnabledProvider).value, isTrue);

    ctrl.osGranted = false;
    await ctrl.refreshFromSystemPermission();
    expect(container.read(remindersEnabledProvider).value, isFalse);
  });

  test('User grants permission in Settings then resumes with prior pref true -> ON and resynced', () async {
    final (ctrl, container) = await make(
        osGranted: false, initialPrefs: {'reminders_enabled': true});
    expect(container.read(remindersEnabledProvider).value, isFalse);

    ctrl.osGranted = true;
    await ctrl.refreshFromSystemPermission();
    expect(container.read(remindersEnabledProvider).value, isTrue);
    expect(ctrl.resyncCalls, 1);
  });

  testWidgets('Profile switch renders OFF when provider state false (never defaults true while loading)', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
              (ref) => Stream.value(ConnectivityResult.wifi)),
          isOfflineProvider.overrideWithValue(false),
          remindersEnabledProvider.overrideWith(
              () => _FixedRemindersController()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: SingleChildScrollView(child: ProfileSettingsSection())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final switchWidget = tester.widget<Switch>(find.byType(Switch).first);
    expect(switchWidget.value, isFalse);
    expect(tester.takeException(), isNull);
  });
}

class _FixedRemindersController extends RemindersEnabledController {
  @override
  Future<bool> build() async => false;
}
