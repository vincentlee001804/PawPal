import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/notifications/notification_service.dart' show ReminderSpec;
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/data/auth_repository.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart' as profile_repo;
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart' as sched_pets;
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/occurrence_engine.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Monthly recurrence with UTC startsAt preserves local wall time and all months', () {
    final janLocal = DateTime(2026, 1, 15, 9, 0);
    final times = OccurrenceEngine.generate(
      startsAt: janLocal.toUtc(),
      recurrence: Recurrence.monthly,
      windowStart: DateTime(2026, 1, 1),
      windowEnd: DateTime(2026, 3, 31, 23, 59),
    );
    expect(times, [
      DateTime(2026, 1, 15, 9),
      DateTime(2026, 2, 15, 9),
      DateTime(2026, 3, 15, 9),
    ]);
    for (final t in times) {
      expect(t.isUtc, isFalse);
    }

    final clamped = OccurrenceEngine.generate(
      startsAt: DateTime(2026, 1, 31, 9).toUtc(),
      recurrence: Recurrence.monthly,
      windowStart: DateTime(2026, 1, 1),
      windowEnd: DateTime(2026, 4, 1),
    );
    expect(clamped, [
      DateTime(2026, 1, 31, 9),
      DateTime(2026, 2, 28, 9),
      DateTime(2026, 3, 31, 9),
    ]);
  });

  test('ScheduleSelectedDay.select converts UTC dueAt to local calendar day', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final utcDue = DateTime.utc(2026, 12, 30, 23, 30);
    final expectedLocal = utcDue.toLocal();
    container.read(scheduleSelectedDayProvider.notifier).select(utcDue);
    final selected = container.read(scheduleSelectedDayProvider);
    expect(selected.year, expectedLocal.year);
    expect(selected.month, expectedLocal.month);
    expect(selected.day, expectedLocal.day);
  });

  test('ReminderScheduler.resyncAll uses unpaged record fetches so >20 record '
      'reminders are not dropped (FR-REC-06/09)', () async {
    final schedRepo = _ReminderSchedRepo();
    final recordsRepo = _ReminderRecordsRepo();
    _FakeReminderScheduler? scheduler;
    final container = ProviderContainer(overrides: [
      supabaseClientProvider.overrideWithValue(
          SupabaseClient('https://example.invalid', 'anon-test-key')),
      scheduleRepositoryProvider.overrideWithValue(schedRepo),
      recordsRepositoryProvider.overrideWithValue(recordsRepo),
      sched_pets.petsRepositoryProvider.overrideWithValue(_EmptySummaryRepo()),
      isOfflineProvider.overrideWithValue(false),
      remindersEnabledProvider.overrideWith(_AlwaysOnRemindersController.new),
      reminderSchedulerProvider.overrideWith((ref) {
        return scheduler ??= _FakeReminderScheduler(ref, stubResync: false);
      }),
    ]);
    addTearDown(container.dispose);

    await container.read(remindersEnabledProvider.future);
    await container.read(reminderSchedulerProvider).resyncAll();

    expect(recordsRepo.pagedCalls, 0,
        reason: 'resyncAll must not use page-1 fetchAppointments/fetchVaccinations');
    expect(recordsRepo.unpagedCalls, 2);
    expect(scheduler!.scheduledSpecs.length, 50); // 25 appointments + 25 vaccinations
    expect(scheduler!.cancelCalls, 1); // cancelAll ran before rebuilding
  });

  test('Pet deletion triggers reminder resync so deleted pet alarms clear (FR-PET-10)',
      () async {
    final holder = _ReminderHolder();
    final petsFake = _DeletePetRepo();
    final container = ProviderContainer(overrides: [
      profile_repo.petsRepositoryProvider.overrideWithValue(petsFake),
      reminderSchedulerProvider.overrideWith(
          (ref) => holder.instance ??= _FakeReminderScheduler(ref)),
    ]);
    addTearDown(container.dispose);

    final err =
        await container.read(profileControllerProvider.notifier).deletePet('pet-1');
    expect(err, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(petsFake.deletedIds, ['pet-1']);
    expect(holder.instance?.resyncCalls, 1);
  });

  test('signOut cancels local alarms only when sign-out succeeds (FR-AUTH-04)', () async {
    final okHolder = _ReminderHolder();
    final okContainer = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuthRepo(shouldFail: false)),
      reminderSchedulerProvider.overrideWith(
          (ref) => okHolder.instance ??= _FakeReminderScheduler(ref)),
    ]);
    addTearDown(okContainer.dispose);
    await okContainer.read(authControllerProvider.notifier).signOut();
    expect(okHolder.instance?.cancelCalls, 1);

    final failHolder = _ReminderHolder();
    final failContainer = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuthRepo(shouldFail: true)),
      reminderSchedulerProvider.overrideWith(
          (ref) => failHolder.instance ??= _FakeReminderScheduler(ref)),
    ]);
    addTearDown(failContainer.dispose);
    await failContainer.read(authControllerProvider.notifier).signOut();
    expect(failHolder.instance?.cancelCalls ?? 0, 0);
  });

  testWidgets('Appointment delete requires confirmation and does not block on 20s reminder resync', (
    tester,
  ) async {
    final repo = _SlowDeleteRecordsRepo();
    await _pumpForm(
      tester,
      repo: repo,
      isAppt: true,
      openLabel: 'OpenAppt',
    );

    await tester.tap(find.text('OpenAppt'));
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentFormScreen), findsOneWidget);

    await tester.tap(find.text('Delete appointment'));
    await _pumpFrames(tester);
    expect(find.text('Delete this appointment?'), findsOneWidget);
    expect(repo.deleteApptCalls, 0, reason: 'No delete before confirmation');

    await tester.tap(find.text('Cancel'));
    await _pumpFrames(tester);
    expect(repo.deleteApptCalls, 0);

    await tester.tap(find.text('Delete appointment'));
    await _pumpFrames(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await _pumpFrames(tester, count: 20); // 2s simulated — far less than 20s resync

    expect(repo.deleteApptCalls, 1);
    expect(find.byType(AppointmentFormScreen), findsNothing,
        reason: 'Form should pop promptly without waiting for global resync');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Vaccination delete confirms and double-tap Save only updates once', (
    tester,
  ) async {
    final repo = _SlowDeleteRecordsRepo();
    await _pumpForm(
      tester,
      repo: repo,
      isAppt: false,
      openLabel: 'OpenVacc',
    );

    await tester.tap(find.text('OpenVacc'));
    await tester.pumpAndSettle();

    final saveFinder = find.text('Save Changes');
    await tester.tap(saveFinder);
    await tester.tap(saveFinder);
    await tester.pump(const Duration(milliseconds: 100));
    expect(repo.updateVaccCalls, 1);
    await _pumpFrames(tester, count: 20);
    expect(find.byType(VaccinationFormScreen), findsNothing);

    await tester.tap(find.text('OpenVacc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete record'));
    await _pumpFrames(tester);
    expect(find.text('Delete this record?'), findsOneWidget);
    expect(repo.deleteVaccCalls, 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await _pumpFrames(tester, count: 20);
    expect(repo.deleteVaccCalls, 1);
    expect(find.byType(VaccinationFormScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpForm(
  WidgetTester tester, {
  required _SlowDeleteRecordsRepo repo,
  required bool isAppt,
  required String openLabel,
}) async {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);

  final appt = Appointment(
    id: 'a1',
    ownerId: 'u1',
    petId: 'p1',
    clinicName: 'Kuching Vet',
    appointmentDate: DateTime(2026, 12, 25),
    appointmentTime: '10:00',
    status: AppointmentStatus.upcoming,
  );
  final vacc = VaccinationRecord(
    id: 'v1',
    ownerId: 'u1',
    petId: 'p1',
    vaccineName: 'Rabies',
    vaccinationDate: DateTime(2026, 11, 1),
    reminderEnabled: true,
    reminderOffsetDays: 7,
  );

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: ElevatedButton(
            onPressed: () => context.push('/form'),
            child: Text(openLabel),
          ),
        ),
      ),
      GoRoute(
        path: '/form',
        builder: (_, _) => isAppt
            ? AppointmentFormScreen(appointment: appt)
            : VaccinationFormScreen(record: vacc),
      ),
    ],
  );
  addTearDown(router.dispose);

  final holder = _ReminderHolder(slowResync: true);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi)),
        isOfflineProvider.overrideWithValue(false),
        recordsRepositoryProvider.overrideWithValue(repo),
        profile_repo.petsRepositoryProvider.overrideWithValue(_OnePetRepo()),
        reminderSchedulerProvider.overrideWith(
            (ref) => holder.instance ??= _FakeReminderScheduler(ref, holder: holder, slowResync: holder.slowResync)),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

class _ReminderHolder {
  _ReminderHolder({this.slowResync = false});
  final bool slowResync;
  final List<Completer<void>> gates = [];
  _FakeReminderScheduler? instance;

  void completeAll() {
    for (final g in gates) {
      if (!g.isCompleted) g.complete();
    }
  }
}

class _FakeReminderScheduler extends ReminderScheduler {
  _FakeReminderScheduler(super.ref, {this.stubResync = true, this.holder, this.slowResync = false});

  final bool stubResync;
  final bool slowResync;
  final _ReminderHolder? holder;
  final scheduledSpecs = <ReminderSpec>[];
  int resyncCalls = 0;
  int cancelCalls = 0;

  @override
  Future<void> resyncAll() async {
    if (!stubResync) return super.resyncAll();
    resyncCalls++;
    if (slowResync) {
      final gate = Completer<void>();
      holder?.gates.add(gate);
      await gate.future;
    }
  }

  @override
  Future<bool> canScheduleExactAlarms() async => true;

  @override
  Future<bool> requestAlarmPermission() async => true;

  @override
  Future<void> cancelAllLocalAlarms() async {
    cancelCalls++;
  }

  @override
  Future<void> scheduleReminder(ReminderSpec spec, {required bool exact}) async {
    scheduledSpecs.add(spec);
  }
}

class _FakeAuthRepo extends AuthRepository {
  _FakeAuthRepo({required this.shouldFail})
      : super(SupabaseClient('https://example.invalid', 'anon-test-key'));

  final bool shouldFail;

  @override
  Future<void> signOut() async {
    if (shouldFail) throw StateError('signout failed');
  }
}

class _DeletePetRepo extends profile_repo.PetsRepository {
  _DeletePetRepo() : super(null);
  final deletedIds = <String>[];

  @override
  Future<List<Pet>> fetchPets() async => const [];

  @override
  Future<void> deletePet(String petId) async => deletedIds.add(petId);
}

class _OnePetRepo extends profile_repo.PetsRepository {
  _OnePetRepo() : super(null);

  @override
  Future<List<Pet>> fetchPets() async => [
        Pet(
          id: 'p1',
          ownerId: 'u1',
          name: 'Milo',
          species: 'Dog',
          dobType: 'unknown',
          gender: 'Male',
        ),
      ];
}

class _SlowDeleteRecordsRepo extends RecordsRepository {
  _SlowDeleteRecordsRepo() : super(null);

  int deleteApptCalls = 0;
  int deleteVaccCalls = 0;
  int updateVaccCalls = 0;

  @override
  Future<void> deleteAppointment(String id) async {
    deleteApptCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  @override
  Future<void> deleteVaccination(String id) async {
    deleteVaccCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  @override
  Future<void> updateVaccination(VaccinationRecord record) async {
    updateVaccCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<List<Appointment>> fetchAppointments({
    String? petId,
    int offset = 0,
    int? limit,
  }) async =>
      const [];

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    String? petId,
    int offset = 0,
    int? limit,
  }) async =>
      const [];

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];
}

class _EmptySummaryRepo extends sched_pets.PetsRepository {
  _EmptySummaryRepo() : super(null);

  @override
  Future<List<sched_pets.PetSummary>> fetchPets() async => const [];
}

class _ReminderSchedRepo extends ScheduleRepository {
  _ReminderSchedRepo() : super.dummy();

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async => const [];

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      const [];
}

class _ReminderRecordsRepo extends RecordsRepository {
  _ReminderRecordsRepo() : super(null);

  int pagedCalls = 0;
  int unpagedCalls = 0;

  @override
  Future<List<Appointment>> fetchAppointments({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    pagedCalls++;
    return const [];
  }

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    pagedCalls++;
    return const [];
  }

  @override
  Future<List<Appointment>> fetchAppointmentsForReminders() async {
    unpagedCalls++;
    final day = DateTime.now().add(const Duration(days: 2));
    return [
      for (var i = 0; i < 25; i++)
        Appointment(
          id: 'r-appt-$i',
          ownerId: 'u1',
          petId: 'p1',
          clinicName: 'Clinic $i',
          appointmentDate: day,
          appointmentTime: '10:00',
          status: AppointmentStatus.upcoming,
        ),
    ];
  }

  @override
  Future<List<VaccinationRecord>> fetchVaccinationsForReminders() async {
    unpagedCalls++;
    final next = DateTime.now().add(const Duration(days: 20));
    return [
      for (var i = 0; i < 25; i++)
        VaccinationRecord(
          id: 'r-vac-$i',
          ownerId: 'u1',
          petId: 'p1',
          vaccineName: 'Vacc $i',
          vaccinationDate: DateTime.now().subtract(const Duration(days: 10)),
          nextVaccinationDate: next,
          reminderEnabled: true,
          reminderOffsetDays: 7,
        ),
    ];
  }
}

class _AlwaysOnRemindersController extends RemindersEnabledController {
  @override
  Future<bool> build() async => true;
}
