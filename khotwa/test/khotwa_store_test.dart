import 'package:flutter_test/flutter_test.dart';

import 'package:khotwa/core/khotwa_store.dart';
import 'package:khotwa/core/models/connection_request.dart';
import 'package:khotwa/core/models/session_log.dart';
import 'package:khotwa/core/models/treatment_plan.dart';

void main() {
  group('KhotwaStore demo data', () {
    test('seeds the doctor, the roster and the pending requests', () {
      final store = KhotwaStore.demo();

      expect(store.doctor.code, 'KH-4092');
      expect(store.connectedPatientCount, 5);
      expect(store.pendingRequestCount, 2);
      expect(store.activePlanCount, 5);
      expect(store.weeklyCompletion().length, 7);
      expect(store.library.length, greaterThanOrEqualTo(15));
      expect(store.doctorNotifications, isNotEmpty);
    });

    test('the patient starts disconnected and unrequested', () {
      final store = KhotwaStore.demo();
      expect(store.currentConnectionStatus, isNull);
      expect(store.planFor(store.currentPatientId), isNotNull);
    });
  });

  group('Connection request handshake', () {
    test('a patient code creates a request the doctor can see', () {
      final store = KhotwaStore.demo();
      final before = store.pendingRequestCount;

      final result = store.sendConnectionRequest(code: 'kh 4092');

      expect(result, ConnectionRequestResult.sent);
      expect(store.currentConnectionStatus, ConnectionStatus.pending);
      expect(store.pendingRequestCount, before + 1);
      expect(
        store.pendingRequests.any((r) => r.patientId == store.currentPatientId),
        isTrue,
      );
      expect(store.doctorNotifications.first.kind.name, 'connectionRequest');
    });

    test('a wrong code is rejected without creating a request', () {
      final store = KhotwaStore.demo();
      final result = store.sendConnectionRequest(code: 'KH-0000');

      expect(result, ConnectionRequestResult.invalidCode);
      expect(store.currentConnectionStatus, isNull);
    });

    test('accepting unlocks the patient and adds them to the roster', () {
      final store = KhotwaStore.demo();
      store.sendConnectionRequest(code: 'KH-4092');
      final request = store.requestFor(store.currentPatientId)!;

      final patient = store.acceptRequest(request.id);

      expect(patient?.id, store.currentPatientId);
      expect(store.currentConnectionStatus, ConnectionStatus.accepted);
      expect(store.connectedPatientCount, 6);
      expect(
        store.patientNotifications.any((n) => n.kind.name == 'connectionAccepted'),
        isTrue,
      );
    });

    test('rejecting stores the reason the patient will see', () {
      final store = KhotwaStore.demo();
      store.sendConnectionRequest(code: 'KH-4092');
      final request = store.requestFor(store.currentPatientId)!;

      store.rejectRequest(request.id, reason: 'Needs a surgical review first.');

      expect(store.currentConnectionStatus, ConnectionStatus.rejected);
      expect(store.currentRejectionReason, 'Needs a surgical review first.');
    });
  });

  group('Level progression', () {
    test('the last exercise of a doctor-approval level asks the doctor', () {
      final store = KhotwaStore.demo();
      store.sendConnectionRequest(code: 'KH-4092');
      store.acceptRequest(store.requestFor(store.currentPatientId)!.id);

      expect(store.levelAwaitingApproval, isFalse);
      store.completeExercise(libraryId: 'squat', points: 50);

      expect(store.levelAwaitingApproval, isTrue);
      expect(
        store.pendingLevelApprovals
            .any((a) => a.patient.id == store.currentPatientId),
        isTrue,
      );
    });

    test('approving a level unlocks the next one for the patient', () {
      final store = KhotwaStore.demo();
      final plan = store.planFor('p-mona')!;
      final levelBefore = plan.levelNumber;

      store.approveLevel('p-mona');

      expect(plan.levelNumber, levelBefore + 1);
      expect(plan.awaitingLevelApproval, isFalse);
      expect(plan.status, PlanStatus.active);
    });
  });

  group('Doctor analytics', () {
    test('adherence and attention lists come from session logs', () {
      final store = KhotwaStore.demo();
      final logs = store.sessionsFor('p-youssef');

      expect(logs, isNotEmpty);
      expect(
        logs.every((s) => s.status != SessionStatus.completed || s.totalReps > 0),
        isTrue,
      );
      expect(store.attentionList(), isNotEmpty);
      expect(store.averageAdherence, inInclusiveRange(0, 1));
      expect(store.averageCompletion, inInclusiveRange(0, 1));
    });
  });
}
