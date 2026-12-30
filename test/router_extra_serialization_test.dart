import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/app.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/router/app_router.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/pet_detail_screen.dart';
import 'package:pawpal/features/profile/presentation/profile_screen.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePetsRepo extends PetsRepository {
  _FakePetsRepo(List<Pet> list) : _list = list, super(null);

  final List<Pet> _list;

  @override
  Future<List<Pet>> fetchPets() async => _list;
}

class _FakeRecordsRepo extends RecordsRepository {
  _FakeRecordsRepo() : super(null);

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

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];
}

class _FakeScheduleRepo extends ScheduleRepository {
  _FakeScheduleRepo() : super.dummy();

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

void main() {
  testWidgets('Route builders handle go_router JSON-roundtripped Map extra '
      'without grey-screen cast exceptions', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final pet = Pet(
      id: 'pet-1',
      ownerId: 'u1',
      name: 'Milo',
      species: 'Dog',
      breed: 'Golden Retriever',
      dobType: 'exact',
      dob: DateTime(2022, 3, 10),
      gender: 'Male',
    );
    final appointment = Appointment(
      id: 'appt-1',
      ownerId: 'u1',
      petId: 'pet-1',
      clinicName: 'Kuching Vet',
      appointmentDate: DateTime(2027, 1, 10),
      status: AppointmentStatus.upcoming,
      appointmentTime: '10:30',
    );
    final record = VaccinationRecord(
      id: 'vac-1',
      ownerId: 'u1',
      petId: 'pet-1',
      vaccineName: 'Rabies',
      vaccinationDate: DateTime(2026, 11, 1),
      nextVaccinationDate: DateTime(2027, 11, 1),
      reminderEnabled: true,
      reminderOffsetDays: 7,
    );
    final activity = CareActivity(
      id: 'act-1',
      ownerId: 'u1',
      petId: 'pet-1',
      type: CareActivityType.feeding,
      title: 'Breakfast',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 20, 8, 0),
      reminderMinutes: ReminderMinutes.tenBefore,
    );

    final router = AppRouter.router;
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
          petsRepositoryProvider.overrideWithValue(_FakePetsRepo([pet])),
          recordsRepositoryProvider.overrideWithValue(_FakeRecordsRepo()),
          scheduleRepositoryProvider.overrideWithValue(_FakeScheduleRepo()),
        ],
        child: const PawPalApp(),
      ),
    );
    await tester.pumpAndSettle();
    router.go(ProfileScreen.path);
    await tester.pumpAndSettle();

    router.push(PetDetailScreen.locationFor(pet.id), extra: pet.toJson());
    await tester.pumpAndSettle();
    expect(find.byType(PetDetailScreen), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('Milo'), findsWidgets);
    expect(tester.takeException(), isNull);

    router.push(EditPetScreen.path, extra: pet.toJson());
    await tester.pumpAndSettle();
    expect(find.byType(EditPetScreen), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);
    router.pop();
    await tester.pumpAndSettle();

    router.push(AppointmentFormScreen.path, extra: appointment.toJson());
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentFormScreen), findsOneWidget);
    expect(find.text('Kuching Vet'), findsWidgets);
    expect(tester.takeException(), isNull);
    router.pop();
    await tester.pumpAndSettle();

    router.push(VaccinationFormScreen.path, extra: record.toJson());
    await tester.pumpAndSettle();
    expect(find.byType(VaccinationFormScreen), findsOneWidget);
    expect(find.text('Rabies'), findsWidgets);
    expect(tester.takeException(), isNull);
    router.pop();
    await tester.pumpAndSettle();

    router.push(AddActivityScreen.path, extra: {
      'activity': activity.toJson(),
      'pivotDueAt': DateTime(2026, 12, 22, 8).toIso8601String(),
    });
    await tester.pumpAndSettle();
    expect(find.byType(AddActivityScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    router.go(ProfileScreen.path);
    await tester.pumpAndSettle();
  });
}
