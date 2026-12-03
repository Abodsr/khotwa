
import 'package:cloud_firestore/cloud_firestore.dart';

enum ConnectionStatus { pending, accepted, rejected }

/// A patient's request to join a doctor's roster.
class ConnectionRequest {
  ConnectionRequest({
    required this.id,
    required this.patientId,
    required this.requestedAt,
    this.status = ConnectionStatus.pending,
    this.noteEn = '',
    this.noteAr = '',
    this.rejectionReason,
    this.respondedAt,
  });

  final String id;
  final String patientId;
  final DateTime requestedAt;

  ConnectionStatus status;

  /// What the patient wrote about their condition when requesting.
  final String noteEn;
  final String noteAr;

  String? rejectionReason;
  DateTime? respondedAt;

  bool get isPending => status == ConnectionStatus.pending;
  bool get isAccepted => status == ConnectionStatus.accepted;
  bool get isRejected => status == ConnectionStatus.rejected;

  // Convert ConnectionRequest object to Firestore data.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patientId': patientId,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'status': status.name,
      'noteEn': noteEn,
      'noteAr': noteAr,
      'rejectionReason': rejectionReason,
      'respondedAt': respondedAt == null
          ? null
          : Timestamp.fromDate(respondedAt!),
    };
  }

  // Create ConnectionRequest object from Firestore data.
  factory ConnectionRequest.fromMap(Map<String, dynamic> map) {
    return ConnectionRequest(
      id: map['id'] as String,
      patientId: map['patientId'] as String,
      requestedAt: map['requestedAt'] is Timestamp
          ? (map['requestedAt'] as Timestamp).toDate()
          : DateTime.now(),
      status: ConnectionStatus.values.firstWhere(
            (value) => value.name == map['status'],
        orElse: () => ConnectionStatus.pending,
      ),
      noteEn: map['noteEn'] as String? ?? '',
      noteAr: map['noteAr'] as String? ?? '',
      rejectionReason: map['rejectionReason'] as String?,
      respondedAt: map['respondedAt'] == null
          ? null
          : (map['respondedAt'] as Timestamp).toDate(),
    );
  }
}
