import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/home/presentation/home_screen.dart';
import 'package:pawpal/features/home/presentation/widgets/pet_progress_bar.dart';
import 'package:pawpal/features/schedule/presentation/widgets/pet_identity.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';

class _Repo extends ScheduleRepository {
  _Repo() : super.dummy();

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async => [
        CareActivity(
          id: 'a1',
          ownerId: 'u1',
          petId: 'p1',
          type: CareActivityType.feeding,
          title: 'Morning Feeding',
          notes: '1.5 cups kibble + omega-3 oil',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 9),
          reminderMinutes: ReminderMinutes.tenBefore,
        ),
        CareActivity(
          id: 'a2',
          ownerId: 'u1',
          petId: 'p1',
          type: CareActivityType.exerciseWalking,
          title: 'Park Walk & Frisbee',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 11),
          reminderMinutes: ReminderMinutes.tenBefore,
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
        dueAt: DateTime(now.year, now.month, now.day, 9),
        status: OccurrenceStatus.completed,
        isExcluded: false,
      ),
      CareOccurrence(
        id: 'o2',
        activityId: 'a2',
        ownerId: 'u1',
        petId: 'p1',
        dueAt: DateTime(now.year, now.month, now.day, 11),
        status: OccurrenceStatus.pending,
        isExcluded: false,
      ),
    ];
  }
}

class _PetsRepo extends PetsRepository {
  _PetsRepo() : super(null);

  @override
  Future<List<Pet>> fetchPets() async => [
        Pet(
          id: 'p1',
          ownerId: 'u1',
          name: 'Milo',
          species: 'Dog',
          breed: 'Golden Retriever',
          dobType: 'unknown',
          gender: 'Male',
        ),
        Pet(
          id: 'p2',
          ownerId: 'u1',
          name: 'Luna',
          species: 'Cat',
          breed: 'British Shorthair',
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
  for (final scale in [1.0, 1.3]) {
    testWidgets('Home timeline lays out cleanly at ${scale}x text',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: ProviderScope(
            overrides: [
              scheduleRepositoryProvider.overrideWithValue(_Repo()),
              recordsRepositoryProvider.overrideWithValue(_RecordsRepo()),
              petsRepositoryProvider.overrideWithValue(_PetsRepo()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Morning Feeding'), findsOneWidget);
      expect(find.text('1 of 2 Completed'), findsOneWidget);
      expect(find.byType(PetProgressBar), findsOneWidget);
      expect(find.text('🐶'), findsWidgets);
      expect(find.byKey(const Key('home-pet-accent-dot')), findsWidgets);
      expect(find.byKey(const Key('home-pet-accent-bar')), findsNothing);
      expect(find.byType(PetIdentityBadge), findsWidgets);
      await tester.ensureVisible(find.text('Park Walk & Frisbee'));
      await tester.pumpAndSettle();
      expect(find.text('Park Walk & Frisbee'), findsOneWidget);
      await tester.ensureVisible(find.text('Need to log something new?'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
