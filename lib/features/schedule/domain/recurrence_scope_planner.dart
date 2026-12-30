import 'package:pawpal/features/schedule/domain/care_activity.dart';

/// The scope of a recurring edit/delete (FR-SCH-12/13).
enum EditScope {
  /// Only the tapped occurrence changes.
  thisOccurrenceOnly,

  /// The tapped occurrence and all later ones; earlier ones keep old data.
  thisAndFuture,

  /// The whole recurring series.
  allOccurrences,
}

/// What the repository must do for a given scope. Pure planning — kept
/// separate from storage so every branch is unit-testable.
sealed class RecurrenceEditPlan {
  const RecurrenceEditPlan();
}

/// Update the template in place ([delete] = delete the whole series).
class UpdateTemplate extends RecurrenceEditPlan {
  const UpdateTemplate({required this.activity, required this.delete});
  final CareActivity activity;
  final bool delete;
}

/// Change a single concrete occurrence (status, reschedule, or exclude).
class PatchSingleOccurrence extends RecurrenceEditPlan {
  const PatchSingleOccurrence({
    required this.activityId,
    required this.petId,
    required this.dueAt,
    this.newDueAt,
    this.exclude = false,
  });
  final String activityId;

  /// Owning pet — care_occurrences.pet_id is NOT NULL (needed on upsert).
  final String petId;

  /// Identifies the concrete occurrence row (unique with activity_id).
  final DateTime dueAt;
  final DateTime? newDueAt;
  final bool exclude;
}

/// Split a series at a pivot: the original stops generating before the
/// pivot, a new (edited) activity starts at the pivot. For deletions,
/// [replacement] is null — the original is only trimmed.
class SplitTemplate extends RecurrenceEditPlan {
  const SplitTemplate({required this.trimmedOriginal, this.replacement});
  final CareActivity trimmedOriginal;
  final CareActivity? replacement;
}

abstract final class RecurrenceScopePlanner {
  /// Plans an edit or delete of [activity] at [pivotDueAt].
  ///
  /// [edited] carries the template changes; null means delete. For
  /// [EditScope.thisOccurrenceOnly] only [edited.startsAt] is meaningful and
  /// acts as the occurrence's new due time (per-occurrence field edits beyond
  /// time/status/exclusion are out of MVP scope — team decision).
  static RecurrenceEditPlan plan({
    required EditScope scope,
    required CareActivity activity,
    required DateTime pivotDueAt,
    CareActivity? edited,
  }) {
    if (activity.recurrence == Recurrence.none) {
      return UpdateTemplate(
        activity: edited ?? activity,
        delete: edited == null,
      );
    }

    return switch (scope) {
      EditScope.thisOccurrenceOnly => PatchSingleOccurrence(
          activityId: activity.id,
          petId: activity.petId,
          dueAt: pivotDueAt,
          newDueAt: edited?.startsAt,
          exclude: edited == null,
        ),
      EditScope.thisAndFuture => SplitTemplate(
          trimmedOriginal: activity.copyWith(
            endsAt: pivotDueAt.subtract(const Duration(seconds: 1)),
          ),
          replacement: edited?.copyWith(
                  id: '', // repository assigns a new id
                  startsAt: pivotDueAt,
                  endsAt: null,
                ),
        ),
      EditScope.allOccurrences => UpdateTemplate(
          activity: edited ?? activity,
          delete: edited == null,
        ),
    };
  }
}
