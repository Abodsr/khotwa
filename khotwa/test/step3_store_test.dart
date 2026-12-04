import 'package:flutter_test/flutter_test.dart';

import 'package:khotwa/core/khotwa_store.dart';
import 'package:khotwa/core/models/app_notification.dart';
import 'package:khotwa/core/models/treatment_plan.dart';

void main() {
  group('Step 3 — patient points and analytics', () {
    test('every connected patient has points the profile can show', () {
      final store = KhotwaStore.demo();

      expect(store.pointsFor(store.currentPatientId), 450);
      for (final patient in store.connectedPatients) {
        expect(store.pointsFor(patient.id), greaterThan(0),
            reason: '${patient.nameEn} should have seeded points');
      }
      expect(store.patientPoints, 450);
    });

    test('finishing an exercise adds points to that patient only', () {
      final store = KhotwaStore.demo();
      final before = store.patientPoints;
      final monaBefore = store.pointsFor('p-mona');

      store.completeExercise(libraryId: 'ws', points: 50);

      expect(store.patientPoints, before + 50);
      expect(store.pointsFor('p-mona'), monaBefore);
    });

    test('weekly progress returns six Monday buckets with real numbers', () {
      final store = KhotwaStore.demo();
      final weeks = store.weeklyProgressFor(store.currentPatientId);

      expect(weeks.length, 6);
      expect(weeks.every((w) => w.weekStart.weekday == DateTime.monday), isTrue);
      expect(weeks.any((w) => w.hasData), isTrue);
      expect(weeks.last.weekStart.isBefore(DateTime.now()), isTrue);

      for (final week in weeks) {
        expect(week.accuracy, inInclusiveRange(0, 1));
        expect(week.completed, greaterThanOrEqualTo(0));
        expect(week.missed, greaterThanOrEqualTo(0));
        if (week.hasData) {
          expect(week.attendance, inInclusiveRange(0, 1));
        }
      }
    });

    test('session counts and rep totals match the session log', () {
      final store = KhotwaStore.demo();
      final sessions = store.sessionsFor('p-youssef');
      final counts = store.sessionStatusCounts('p-youssef');

      expect(counts.values.fold<int>(0, (a, b) => a + b), sessions.length);
      expect(
        store.totalCorrectRepsFor('p-youssef'),
        sessions.fold<int>(0, (sum, s) => sum + s.correctReps),
      );
      expect(
        store.totalIncorrectRepsFor('p-youssef'),
        sessions.fold<int>(0, (sum, s) => sum + s.incorrectReps),
      );
    });

    test('the needs-attention filter agrees with the dashboard feed', () {
      final store = KhotwaStore.demo();
      final feed = store.attentionList().map((a) => a.patient.id).toSet();
      final filtered = store.connectedPatients
          .where((p) => store.needsAttention(p.id))
          .map((p) => p.id)
          .toSet();

      expect(filtered, feed);
    });
  });

  group('Step 3 — plan actions from the profile', () {
    test('editing a plan pushes "plan updated" to the patient app', () {
      final store = KhotwaStore.demo();
      final plan = store.planFor(store.currentPatientId)!;

      store.updatePlanSettings(
        patientId: store.currentPatientId,
        titleEn: 'ACL Rehab — Phase 2',
        titleAr: 'تأهيل الرباط — المرحلة 2',
        scheduleDays: const {DateTime.monday, DateTime.wednesday},
        progressionRule: ProgressionRule.automatic,
      );

      expect(plan.titleEn, 'ACL Rehab — Phase 2');
      expect(plan.titleAr, 'تأهيل الرباط — المرحلة 2');
      expect(plan.scheduleDays, {DateTime.monday, DateTime.wednesday});
      expect(plan.progressionRule, ProgressionRule.automatic);
      expect(store.patientNotifications.first.kind, NotificationKind.planUpdated);
    });

    test('editing another patient does not notify the demo patient', () {
      final store = KhotwaStore.demo();
      final before = store.patientNotifications.length;

      store.updatePlanSettings(patientId: 'p-omar', titleEn: 'Cuff — week 5');

      expect(store.planFor('p-omar')!.titleEn, 'Cuff — week 5');
      expect(store.patientNotifications.length, before);
    });

    test('pausing and resuming a plan syncs to the patient app', () {
      final store = KhotwaStore.demo();

      store.pausePlan(store.currentPatientId);
      expect(store.isPlanPaused(store.currentPatientId), isTrue);
      expect(
        store.planFor(store.currentPatientId)!.status,
        PlanStatus.paused,
      );
      expect(store.patientNotifications.first.kind, NotificationKind.planUpdated);

      store.resumePlan(store.currentPatientId);
      expect(store.isPlanPaused(store.currentPatientId), isFalse);
      expect(
        store.planFor(store.currentPatientId)!.status,
        PlanStatus.active,
      );
    });

    test('approving from the profile advances the level for the patient', () {
      final store = KhotwaStore.demo();
      store.sendConnectionRequest(code: 'KH-4092');
      store.acceptRequest(store.requestFor(store.currentPatientId)!.id);

      // Finish the active level of the demo patient.
      store.completeExercise(libraryId: 'squat', points: 50);
      expect(store.levelAwaitingApproval, isTrue);

      final plan = store.currentPatientPlan!;
      final before = plan.levelNumber;
      store.approveLevel(store.currentPatientId);

      expect(plan.levelNumber, before + 1);
      expect(plan.awaitingLevelApproval, isFalse);
      expect(store.levelAwaitingApproval, isFalse);
      expect(
        store.patientNotifications
            .any((n) => n.kind == NotificationKind.levelUnlocked),
        isTrue,
      );
    });
  });
}
