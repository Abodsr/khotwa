enum ConnectionStatus { pending, accepted, rejected }

/// A patient's request to join a doctor's roster.
///
/// This is the handshake both experiences share: the patient creates it from
/// the doctor-code screen, the doctor accepts or rejects it from Connection
/// Requests, and the patient app derives its unlocked state from [status].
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
}
