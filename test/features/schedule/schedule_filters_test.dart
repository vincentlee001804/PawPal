import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart' as profile;
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/presentation/schedule_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/month_calendar.dart';
import 'package:pawpal/features/schedule/presentation/widgets/pet_identity.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ScheduleRepo extends ScheduleRepository {
  _ScheduleRepo() : super.dummy();

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async => [
        CareActivity(
          id: 'a1',
          ownerId: 'u1',
          petId: 'p1',
          type: CareActivityType.feeding,
          title: 'Morning feeding',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 8),
          reminderMinutes: ReminderMinutes.atTime,
        ),
        CareActivity(
          id: 'a2',
          ownerId: 'u1',
          petId: 'p2',
          type: CareActivityType.groomingBathing,
          title: 'Bath time',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 10),
          reminderMinutes: ReminderMinutes.atTime,
        ),
      ];

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async {
    final now = DateTime.now();
    return [
      CareOccurrence(
        id: 'o1',
        activityId: 'a1',
        ownerId: 'u1',
        petId: 'p1',
        dueAt: DateTime(now.year, now.month, now.day, 8),
        status: OccurrenceStatus.completed,
        isExcluded: false,
      ),
      CareOccurrence(
        id: 'o2',
        activityId: 'a2',
        ownerId: 'u1',
        petId: 'p2',
        dueAt: DateTime(now.year, now.month, now.day, 10),
        status: OccurrenceStatus.pending,
        isExcluded: false,
      ),
    ];
  }
}

class _PetsRepo extends profile.PetsRepository {
  _PetsRepo() : super(null);

  @override
  Future<List<Pet>> fetchPets() async => [
        Pet(
          id: 'p1',
          ownerId: 'u1',
          name: 'Buddy',
          species: 'Dog',
          dobType: 'unknown',
          gender: 'Male',
        ),
        Pet(
          id: 'p2',
          ownerId: 'u1',
          name: 'Mochi',
          species: 'Cat',
          dobType: 'unknown',
          gender: 'Female',
        ),
      ];
}

class _RecordsRepo extends RecordsRepository {
  _RecordsRepo() : super(null);

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];
}

void main() {
  testWidgets('Scheduler filter rows show pet avatars, status icons and filter entries',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        connectivityProvider
            .overrideWith((ref) => Stream.value(ConnectivityResult.wifi)),
        scheduleRepositoryProvider.overrideWithValue(_ScheduleRepo()),
        recordsRepositoryProvider.overrideWithValue(_RecordsRepo()),
        profile.petsRepositoryProvider.overrideWithValue(_PetsRepo()),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const ScheduleScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('All Pets'), findsOneWidget);
    expect(find.text('All Status'), findsOneWidget);
    expect(find.text('All status'), findsNothing);
    expect(find.byIcon(Icons.filter_list), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsWidgets);
    expect(find.text('Morning feeding'), findsOneWidget);
    expect(find.text('Bath time'), findsOneWidget);
    expect(find.byKey(const Key('pet-accent-bar')), findsNothing);
    expect(find.byType(PetIdentityBadge), findsNWidgets(2));
    expect(
      tester.widget<MonthCalendar>(find.byType(MonthCalendar)).dayColors,
      isNotEmpty,
    );

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Mochi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Mochi'));
    await tester.pumpAndSettle();
    expect(find.text('Morning feeding'), findsNothing);
    expect(find.text('Bath time'), findsOneWidget);
    expect(find.byKey(const Key('pet-accent-bar')), findsNothing);
    expect(find.byType(PetIdentityBadge), findsNothing);

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'All Pets'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'All Pets'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Done'));
    await tester.pumpAndSettle();
    expect(find.text('Morning feeding'), findsOneWidget);
    expect(find.text('Bath time'), findsNothing);
  });
}
