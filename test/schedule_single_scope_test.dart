import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeScheduleRepo extends ScheduleRepository {
  _FakeScheduleRepo() : super.dummy();

  final List<RecurrenceEditPlan> plans = [];
  Object? planError;

  @override
  Future<void> applyPlan(RecurrenceEditPlan plan) async {
    if (planError != null) throw planError!;
    plans.add(plan);
  }

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async => const [];

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      const [];

  @override
  Future<List<CareActivity>> fetchCachedActivities({String? petId}) async =>
      const [];

  @override
  Future<List<CareOccurrence>> fetchCachedOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      const [];

  @override
  Future<void> materialize(CareActivity activity, DateTime now) async {}
}

class _FakeRecordsRepo extends RecordsRepository {
  _FakeRecordsRepo() : super(null);

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];

  @override
  Future<List<Appointment>> fetchAppointments({
    int offset = 0,
    int? limit,
    String? petId,
  }) async =>
      const [];

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    int offset = 0,
    int? limit,
    String? petId,
  }) async =>
      const [];
}

class _FakePetsRepo extends PetsRepository {
  _FakePetsRepo() : super(null);

  @override
  Future<List<Pet>> fetchPets() async => [
        Pet(
          id: 'p1',
          ownerId: 'u1',
          name: 'Luna',
          species: 'Cat',
          dobType: 'unknown',
          gender: 'Female',
        ),
      ];
}

Future<void> _pumpBounded(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  final seriesStartLocal = DateTime(2026, 12, 28, 18, 30);
  final pivotLocal = DateTime(2026, 12, 29, 18, 30);
  final weekly = CareActivity(
    id: 'a-weekly',
    ownerId: 'u1',
    petId: 'p1',
    type: CareActivityType.exerciseWalking,
    title: 'Evening Walk',
    recurrence: Recurrence.weekly,
    startsAt: seriesStartLocal.toUtc(),
    reminderMinutes: ReminderMinutes.thirtyBefore,
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpEditForm(
    WidgetTester tester, {
    required _FakeScheduleRepo repo,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: ElevatedButton(
              onPressed: () => context.push(
                '/edit',
                extra: EditActivityArgs(
                  activity: weekly,
                  pivotDueAt: pivotLocal.toUtc(),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
        GoRoute(
          path: '/edit',
          builder: (_, state) =>
              AddActivityScreen(args: state.extra as EditActivityArgs?),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
          scheduleRepositoryProvider.overrideWithValue(repo),
          recordsRepositoryProvider.overrideWithValue(_FakeRecordsRepo()),
          petsRepositoryProvider.overrideWithValue(_FakePetsRepo()),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(AddActivityScreen), findsOneWidget);
  }

  testWidgets('Single-occurrence edit prefills tapped date and plans with that date (FR-SCH-12)', (
    tester,
  ) async {
    final repo = _FakeScheduleRepo();
    await pumpEditForm(tester, repo: repo);

    expect(find.text('29/12/2026'), findsOneWidget);
    expect(find.text('18:30'), findsOneWidget);

    await tester.tap(find.text('Save Changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Default scope is This occurrence only.
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _pumpBounded(tester);

    expect(repo.plans, hasLength(1));
    final plan = repo.plans.single as PatchSingleOccurrence;
    expect(plan.petId, 'p1');
    expect(plan.activityId, 'a-weekly');
    expect(plan.dueAt.toUtc(), pivotLocal.toUtc());
    expect(plan.newDueAt, isNotNull);
    final newLocal = plan.newDueAt!.toLocal();
    expect(newLocal.year, 2026);
    expect(newLocal.month, 12);
    expect(newLocal.day, 29);
    expect(newLocal.hour, 18);
    expect(newLocal.minute, 30);
    expect(find.byType(AddActivityScreen), findsNothing);
  });

  testWidgets('Single-occurrence delete plan carries petId for NOT NULL upsert (FR-SCH-13)', (
    tester,
  ) async {
    final repo = _FakeScheduleRepo();
    await pumpEditForm(tester, repo: repo);

    await tester.tap(find.text('Delete activity'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Default scope in dialog is This occurrence only.
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await _pumpBounded(tester);

    expect(repo.plans, hasLength(1));
    final plan = repo.plans.single as PatchSingleOccurrence;
    expect(plan.exclude, isTrue);
    expect(plan.petId, 'p1');
    expect(plan.dueAt.toUtc(), pivotLocal.toUtc());
    expect(find.byType(AddActivityScreen), findsNothing);
  });

  testWidgets('Failed save keeps form open and shows clean message without raw prefixes', (
    tester,
  ) async {
    final repo = _FakeScheduleRepo()
      ..planError = StateError(
          'Offline — editing needs internet (FR-OFF-02). Your saved data is still visible.');
    await pumpEditForm(tester, repo: repo);

    await tester.tap(find.text('Save Changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }

    expect(find.byType(AddActivityScreen), findsOneWidget);
    expect(
      find.text('Offline — editing needs internet. Your saved data is still visible.'),
      findsOneWidget,
    );
    expect(find.textContaining('Bad state:'), findsNothing);
    expect(repo.plans, isEmpty);
  });

  testWidgets('All-occurrences edit without time change keeps series start date', (
    tester,
  ) async {
    final repo = _FakeScheduleRepo();
    await pumpEditForm(tester, repo: repo);

    await tester.tap(find.text('Save Changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('All occurrences'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _pumpBounded(tester);

    expect(repo.plans, hasLength(1));
    final plan = repo.plans.single as UpdateTemplate;
    final localStart = plan.activity.startsAt.toLocal();
    expect(localStart.day, 28);
    expect(localStart.month, 12);
    expect(localStart.hour, 18);
    expect(localStart.minute, 30);
  });
}
