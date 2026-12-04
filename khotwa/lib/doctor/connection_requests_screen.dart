
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/khotwa_store.dart';
import '../core/l10n.dart';
import '../core/models/connection_request.dart';
import '../shared/widgets/empty_state.dart';
import '../theme.dart';

// ------------------------------------------------------------
// Connection Requests — Firestore

class ConnectionRequestsScreen extends StatefulWidget {
  const ConnectionRequestsScreen({
    super.key,
    required this.onOpenPatients,
  });

  final VoidCallback onOpenPatients;

  @override
  State<ConnectionRequestsScreen> createState() =>
      _ConnectionRequestsScreenState();
}

class _ConnectionRequestsScreenState
    extends State<ConnectionRequestsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs =
  TabController(length: 3, vsync: this);

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String? get _doctorUid =>
      (!context.read<KhotwaStore>().isDemo && Firebase.apps.isNotEmpty)
          ? FirebaseAuth.instance.currentUser?.uid
          : null;

  CollectionReference<Map<String, dynamic>> get _requests {
    return _firestore
        .collection('doctors')
        .doc(_doctorUid)
        .collection('requests');
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    if (store.isDemo || Firebase.apps.isEmpty) {
      return _buildDemoContent(store);
    }

    final doctorUid = _doctorUid;

    if (doctorUid == null) {
      return Center(
        child: Text(
          context.tr(
            'Please log in again.',
            'من فضلك سجّل الدخول مرة أخرى.',
          ),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _requests
          .orderBy('requestedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                context.tr(
                  'Could not load requests: ${snapshot.error}',
                  'حصل خطأ أثناء تحميل الطلبات: ${snapshot.error}',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final documents = snapshot.data?.docs ?? [];

        final pending = documents
            .where((doc) => doc.data()['status'] == 'pending')
            .toList();

        final accepted = documents
            .where((doc) => doc.data()['status'] == 'accepted')
            .toList();

        final rejected = documents
            .where((doc) => doc.data()['status'] == 'rejected')
            .toList();

        return _buildContent(
          pending: pending,
          accepted: accepted,
          rejected: rejected,
        );
      },
    );
  }

  Widget _buildDemoContent(KhotwaStore store) {
    final pending = store.pendingRequests;
    final accepted = store.acceptedRequests;
    final rejected = store.rejectedRequests;
    final width = MediaQuery.sizeOf(context).width;

    Widget demoList(List<ConnectionRequest> list, String type) {
      if (list.isEmpty) {
        return _emptyForType(type);
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final r = list[index];
          final patient = store.patientById(r.patientId);
          final name = patient != null
              ? (context.isArabicNow ? patient.nameAr : patient.nameEn)
              : 'Patient';
          return _RequestCard(
            data: {
              'patientName': name,
              'patientEmail': patient?.email ?? '',
              'rejectionReason': r.rejectionReason ?? '',
              'requestedAt': Timestamp.fromDate(r.requestedAt),
              if (r.respondedAt != null)
                'respondedAt': Timestamp.fromDate(r.respondedAt!),
            },
            type: type,
            onAccept: type == 'pending' ? () => store.acceptRequest(r.id) : null,
            onReject: type == 'pending'
                ? () => store.rejectRequest(r.id, reason: 'Declined by doctor')
                : null,
            onOpenPatients: widget.onOpenPatients,
          );
        },
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(width, pending.length, accepted.length, rejected.length),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  demoList(pending, 'pending'),
                  demoList(accepted, 'accepted'),
                  demoList(rejected, 'rejected'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(double width, int pendingCount, int acceptedCount, int rejectedCount) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        width >= 900 ? 24 : 16,
        20,
        width >= 900 ? 24 : 16,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Connection requests', 'طلبات الاتصال'),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: K.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'Patients who used your doctor code.',
              'المرضى اللي استخدموا كود الدكتور الخاص بيك.',
            ),
            style: const TextStyle(fontSize: 12.5, color: K.muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: K.navy,
            unselectedLabelColor: K.muted,
            indicatorColor: K.navy,
            indicatorWeight: 3,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            tabs: [
              Tab(text: context.tr('Pending ($pendingCount)', 'معلّقة ($pendingCount)')),
              Tab(text: context.tr('Accepted ($acceptedCount)', 'مقبولة ($acceptedCount)')),
              Tab(text: context.tr('Rejected ($rejectedCount)', 'مرفوضة ($rejectedCount)')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyForType(String type) {
    final title = type == 'pending'
        ? context.tr('No pending connection requests', 'مفيش طلبات اتصال معلّقة')
        : type == 'accepted'
            ? context.tr('No accepted requests yet', 'مفيش طلبات مقبولة لسه')
            : context.tr('No rejected requests', 'مفيش طلبات مرفوضة');
    final message = type == 'pending'
        ? context.tr('New requests appear when a patient enters your code.', 'الطلبات الجديدة هتظهر لما مريض يدخل الكود بتاعك.')
        : '';
    return EmptyState(
      icon: Icons.person_add_alt_1_rounded,
      title: title,
      message: message,
    );
  }

  Widget _buildContent({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> pending,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> accepted,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> rejected,
  }) {
    final width = MediaQuery.sizeOf(context).width;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                width >= 900 ? 24 : 16,
                20,
                width >= 900 ? 24 : 16,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'Connection requests',
                      'طلبات الاتصال',
                    ),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: K.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'Patients who used your doctor code.',
                      'المرضى اللي استخدموا كود الدكتور الخاص بيك.',
                    ),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: K.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TabBar(
                    controller: _tabs,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: K.navy,
                    unselectedLabelColor: K.muted,
                    indicatorColor: K.navy,
                    indicatorWeight: 3,
                    dividerColor: Colors.transparent,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                    tabs: [
                      Tab(
                        text: context.tr(
                          'Pending (${pending.length})',
                          'معلّقة (${pending.length})',
                        ),
                      ),
                      Tab(
                        text: context.tr(
                          'Accepted (${accepted.length})',
                          'مقبولة (${accepted.length})',
                        ),
                      ),
                      Tab(
                        text: context.tr(
                          'Rejected (${rejected.length})',
                          'مرفوضة (${rejected.length})',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildRequestList(pending, type: 'pending'),
                  _buildRequestList(accepted, type: 'accepted'),
                  _buildRequestList(rejected, type: 'rejected'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestList(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> requests, {
        required String type,
      }) {
    if (requests.isEmpty) {
      final title = type == 'pending'
          ? context.tr(
        'No pending connection requests',
        'مفيش طلبات اتصال معلّقة',
      )
          : type == 'accepted'
          ? context.tr(
        'No accepted requests yet',
        'مفيش طلبات مقبولة لسه',
      )
          : context.tr(
        'No rejected requests',
        'مفيش طلبات مرفوضة',
      );

      final message = type == 'pending'
          ? context.tr(
        'New requests appear when a patient enters your code.',
        'الطلبات الجديدة هتظهر لما مريض يدخل الكود بتاعك.',
      )
          : '';

      return EmptyState(
        icon: Icons.person_add_alt_1_rounded,
        title: title,
        message: message,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final doc = requests[index];

        return _RequestCard(
          data: doc.data(),
          type: type,
          onAccept: type == 'pending'
              ? () => _acceptRequest(doc)
              : null,
          onReject: type == 'pending'
              ? () => _rejectRequest(doc)
              : null,
          onOpenPatients: widget.onOpenPatients,
        );
      },
    );
  }

  // ----------------------------------------------------------
  // Accept request

  Future<void> _acceptRequest(
      QueryDocumentSnapshot<Map<String, dynamic>> requestDoc,
      ) async {
    final doctorUid = _doctorUid;

    if (doctorUid == null) return;

    final isAr = context.isArabicNow;

    final data = requestDoc.data();
    final patientUid = data['patientId'] as String?;

    if (patientUid == null || patientUid.isEmpty) {
      _showMessage(
        isAr
            ? 'بيانات المريض ناقصة.'
            : 'Patient information is missing.',
      );
      return;
    }

    try {
      final batch = _firestore.batch();

      final patientRef = _firestore
          .collection('doctors')
          .doc(doctorUid)
          .collection('patients')
          .doc(patientUid);

      // Add patient to this doctor's patient list.
      batch.set(
        patientRef,
        {
          'patientUid': patientUid,
          'patientName': data['patientName'] ?? '',
          'patientEmail': data['patientEmail'] ?? '',
          'doctorUid': doctorUid,
          'connectedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // Update request status.
      batch.update(
        requestDoc.reference,
        {
          'status': 'accepted',
          'respondedAt': FieldValue.serverTimestamp(),
        },
      );

      await batch.commit();

      // Refresh the doctor's patients from Firestore.
      await context.read<KhotwaStore>().refreshDoctorData();

      if (!mounted) return;

      _showMessage(
        isAr
            ? 'تم قبول المريض وإضافته لقائمة المرضى.'
            : 'Patient accepted and added to My Patients.',
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage(
        isAr
            ? 'تعذر قبول الطلب: ${e.message ?? e.code}'
            : 'Could not accept request: ${e.message ?? e.code}',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        isAr ? 'حدث خطأ: $e' : 'Error: $e',
      );
    }
  }

  // ----------------------------------------------------------
  // Reject request

  Future<void> _rejectRequest(
      QueryDocumentSnapshot<Map<String, dynamic>> requestDoc,
      ) async {
    final isAr = context.isArabicNow;

    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: K.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          isAr ? 'رفض الطلب؟' : 'Reject request?',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: K.navy,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'المريض هيشوف إن الطلب اترفض. السبب اختياري.'
                  : 'The patient will see the request as declined. The reason is optional.',
              style: const TextStyle(
                fontSize: 12.5,
                color: K.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(
                labelText: isAr
                    ? 'السبب (اختياري)'
                    : 'Reason (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text,
            ),
            child: Text(isAr ? 'رفض' : 'Reject'),
          ),
        ],
      ),
    );

    final reasonText = reason?.trim() ?? '';
    controller.dispose();

    if (reason == null || !mounted) return;

    try {
      await requestDoc.reference.update({
        'status': 'rejected',
        'rejectionReason': reasonText,
        'respondedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showMessage(
        isAr ? 'تم رفض الطلب.' : 'Request rejected.',
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage(
        isAr
            ? 'تعذر رفض الطلب: ${e.message ?? e.code}'
            : 'Could not reject request: ${e.message ?? e.code}',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        isAr ? 'حدث خطأ: $e' : 'Error: $e',
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ------------------------------------------------------------
// Firestore Request Card

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.data,
    required this.type,
    required this.onAccept,
    required this.onReject,
    required this.onOpenPatients,
  });

  final Map<String, dynamic> data;
  final String type;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback onOpenPatients;

  @override
  Widget build(BuildContext context) {
    final name = data['patientName'] as String? ?? 'Patient';
    final email = data['patientEmail'] as String? ?? '';
    final reason = data['rejectionReason'] as String? ?? '';

    final requestedTimestamp = data['requestedAt'];
    final respondedTimestamp = data['respondedAt'];

    final requestedAt = requestedTimestamp is Timestamp
        ? requestedTimestamp.toDate()
        : null;

    final respondedAt = respondedTimestamp is Timestamp
        ? respondedTimestamp.toDate()
        : null;

    final statusColor = type == 'pending'
        ? K.amber
        : type == 'accepted'
        ? K.green
        : K.red;

    final statusText = type == 'pending'
        ? context.tr('Pending', 'معلّق')
        : type == 'accepted'
        ? context.tr('Connected', 'متصل')
        : context.tr('Rejected', 'مرفوض');

    return kCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: K.navy,
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: K.navy,
                        fontSize: 15,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: K.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              statusChip(
                statusText,
                statusColor,
                icon: type == 'pending'
                    ? Icons.schedule_rounded
                    : type == 'accepted'
                    ? Icons.link_rounded
                    : Icons.close_rounded,
              ),
            ],
          ),

          if (requestedAt != null) ...[
            const SizedBox(height: 12),
            Text(
              context.tr(
                'Requested ${relativeTimeLabel(requestedAt)} ago',
                'اتطلب من ${relativeTimeLabel(requestedAt)}',
              ),
              style: const TextStyle(
                fontSize: 11.5,
                color: K.muted,
              ),
            ),
          ],

          if (type == 'accepted' && respondedAt != null) ...[
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Accepted ${relativeTimeLabel(respondedAt)} ago',
                'اتقبل من ${relativeTimeLabel(respondedAt)}',
              ),
              style: const TextStyle(
                fontSize: 11.5,
                color: K.muted,
              ),
            ),
          ],

          if (type == 'rejected') ...[
            const SizedBox(height: 10),
            Text(
              reason.isEmpty
                  ? context.tr(
                'Rejected without a reason.',
                'اترفض من غير سبب.',
              )
                  : context.tr(
                'Reason: $reason',
                'السبب: $reason',
              ),
              style: const TextStyle(
                fontSize: 12,
                color: K.muted,
                height: 1.45,
              ),
            ),
          ],

          if (type == 'pending') ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: K.red,
                      side: BorderSide(
                        color: K.red.withValues(alpha: 0.5),
                      ),
                      minimumSize: const Size(0, 44),
                    ),
                    child: Text(
                      context.tr('Reject', 'رفض'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: onAccept,
                    icon: const Icon(
                      Icons.check_rounded,
                      size: 18,
                    ),
                    label: Text(
                      context.tr(
                        'Accept & add patient',
                        'اقبل وأضف المريض',
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (type == 'accepted') ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onOpenPatients,
              icon: const Icon(
                Icons.groups_rounded,
                size: 17,
              ),
              label: Text(
                context.tr(
                  'Open My Patients',
                  'افتح قائمة المرضى',
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Relative time

String relativeTimeLabel(DateTime dateTime) {
  final difference = DateTime.now().difference(dateTime);

  if (difference.inSeconds < 60) {
    return 'just now';
  }

  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} minutes';
  }

  if (difference.inHours < 24) {
    return '${difference.inHours} hours';
  }

  if (difference.inDays < 30) {
    return '${difference.inDays} days';
  }

  if (difference.inDays < 365) {
    return '${(difference.inDays / 30).floor()} months';
  }

  return '${(difference.inDays / 365).floor()} years';
}
