import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/khotwa_store.dart';
import '../core/l10n.dart';
import '../core/models/app_notification.dart';
import '../core/models/connection_request.dart';
import '../core/models/patient.dart';
import '../shared/widgets/empty_state.dart';
import '../theme.dart';

/// Screen 3 — Connection Requests.
///
/// Accepting here is what unlocks the patient app: the same store flips the
/// patient's status from pending to accepted, and the patient shell rebuilds
/// straight into the home dashboard.
class ConnectionRequestsScreen extends StatefulWidget {
  const ConnectionRequestsScreen({super.key, required this.onOpenPatients});

  final VoidCallback onOpenPatients;

  @override
  State<ConnectionRequestsScreen> createState() =>
      _ConnectionRequestsScreenState();
}

class _ConnectionRequestsScreenState extends State<ConnectionRequestsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final pending = store.pendingRequests;
    final accepted = store.acceptedRequests;
    final rejected = store.rejectedRequests;
    final width = MediaQuery.sizeOf(context).width;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  width >= 900 ? 24 : 16, 20, width >= 900 ? 24 : 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('Connection requests', 'طلبات الاتصال'),
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: K.navy),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'Patients who used your code ${store.doctor.code}. Accepting adds them to My Patients and unlocks their app.',
                      'المرضى اللي استخدموا كودك ${store.doctor.code}. القبول بيضيفهم للمرضى ويفتح تطبيقهم.',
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
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13),
                    unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13),
                    tabs: [
                      Tab(text: context.tr('Pending (${pending.length})',
                          'معلّقة (${pending.length})')),
                      Tab(text: context.tr('Accepted (${accepted.length})',
                          'مقبولة (${accepted.length})')),
                      Tab(text: context.tr('Rejected (${rejected.length})',
                          'مرفوضة (${rejected.length})')),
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
                  _RequestList(
                    requests: pending,
                    emptyTitle: context.tr('No pending connection requests',
                        'مفيش طلبات اتصال معلّقة'),
                    emptyMessage: context.tr(
                      'New requests appear the moment a patient enters your code.',
                      'الطلبات الجديدة بتظهر أول ما مريض يكتب كودك.',
                    ),
                    builder: (request) => _PendingCard(
                      request: request,
                      onAccept: () => _accept(request),
                      onReject: () => _reject(request),
                    ),
                  ),
                  _RequestList(
                    requests: accepted,
                    emptyTitle: context.tr('No accepted requests yet',
                        'مفيش طلبات مقبولة بعد'),
                    emptyMessage: context.tr(
                      'Accepted patients move to My Patients with their plan.',
                      'المرضى المقبولين بيروحوا للمرضى مع خطتهم.',
                    ),
                    builder: (request) => _AcceptedCard(
                      request: request,
                      onOpenPatients: widget.onOpenPatients,
                    ),
                  ),
                  _RequestList(
                    requests: rejected,
                    emptyTitle: context.tr('Nothing rejected', 'مفيش طلبات مرفوضة'),
                    emptyMessage: context.tr(
                      'Rejected requests stay here with the reason you gave.',
                      'الطلبات المرفوضة بتفضل هنا مع السبب.',
                    ),
                    builder: (request) => _RejectedCard(request: request),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _accept(ConnectionRequest request) {
    final store = context.read<KhotwaStore>();
    final messenger = ScaffoldMessenger.of(context);
    final patient = store.acceptRequest(request.id);
    if (patient == null) return;

    final isCurrentPatient = patient.id == store.currentPatientId;
    messenger.showSnackBar(SnackBar(
      content: Text(isCurrentPatient
          ? context.tr(
              '${patient.nameEn} connected — the patient app is unlocked',
              '${patient.nameAr} اتصل — تطبيق المريض اتفتح',
            )
          : context.tr(
              '${patient.nameEn} is now in My Patients',
              '${patient.nameAr} بقى في قائمة المرضى',
            )),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _reject(ConnectionRequest request) async {
    final patient = context.read<KhotwaStore>().patientById(request.patientId);
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: K.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          context.tr('Reject request?', 'رفض الطلب؟'),
          style: const TextStyle(fontWeight: FontWeight.w800, color: K.navy),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                '${patient?.nameEn ?? 'This patient'} will see the request as declined. The reason is optional.',
                '${patient?.nameAr ?? 'المريض'} هيشوف الطلب مرفوض. السبب اختياري.',
              ),
              style: const TextStyle(fontSize: 12.5, color: K.muted, height: 1.45),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(
                labelText: context.tr('Reason (optional)', 'السبب (اختياري)'),
                hintText: context.tr('e.g. needs a surgical review first',
                    'مثلاً محتاج مراجعة جراحية الأول'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.tr('Cancel', 'إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, ''),
            child: Text(context.tr('Reject without reason',
                'رفض من غير سبب')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(context.tr('Reject', 'رفض')),
          ),
        ],
      ),
    );

    if (reason == null) return;
    if (!mounted) return;

    final store = context.read<KhotwaStore>();
    final messenger = ScaffoldMessenger.of(context);
    final rejected = store.rejectRequest(request.id, reason: reason);
    if (rejected == null) return;
    messenger.showSnackBar(SnackBar(
      content: Text(context.tr(
        'Request from ${rejected.nameEn} declined',
        'طلب ${rejected.nameAr} اترفض',
      )),
      behavior: SnackBarBehavior.floating,
    ));
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({
    required this.requests,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.builder,
  });

  final List<ConnectionRequest> requests;
  final String emptyTitle;
  final String emptyMessage;
  final Widget Function(ConnectionRequest request) builder;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return EmptyState(
        icon: Icons.person_add_alt_1_rounded,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
          width >= 900 ? 24 : 16, 8, width >= 900 ? 24 : 16, 28),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => builder(requests[index]),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  final ConnectionRequest request;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final patient = context.watch<KhotwaStore>().patientById(request.patientId);
    if (patient == null) return const SizedBox.shrink();
    final narrow = MediaQuery.sizeOf(context).width < 620;

    final actions = narrow
        ? Column(children: [
            FilledButton.icon(
              onPressed: onAccept,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(context.tr('Accept & unlock app',
                  'اقبل وافتح التطبيق')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onReject,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                side: BorderSide(color: K.red.withValues(alpha: 0.5)),
                foregroundColor: K.red,
              ),
              child: Text(context.tr('Reject', 'رفض')),
            ),
          ])
        : Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onReject,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  side: BorderSide(color: K.red.withValues(alpha: 0.5)),
                  foregroundColor: K.red,
                ),
                child: Text(context.tr('Reject', 'رفض')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: onAccept,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(context.tr('Accept & unlock app',
                    'اقبل وافتح التطبيق')),
                style:
                    FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              ),
            ),
          ]);

    return kCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _PatientHeader(
          patient: patient,
          trailing: statusChip(
            context.tr('Pending', 'معلّق'),
            K.amber,
            icon: Icons.schedule_rounded,
          ),
        ),
        if (request.noteEn.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: K.bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              context.tr(request.noteEn, request.noteAr),
              style: const TextStyle(
                  fontSize: 12.5, height: 1.5, color: K.text),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          context.tr(
            'Requested ${relativeTimeLabel(request.requestedAt)} ago',
            'اتطلب من ${relativeTimeLabel(request.requestedAt)}',
          ),
          style: const TextStyle(fontSize: 11.5, color: K.muted),
        ),
        const SizedBox(height: 14),
        actions,
      ]),
    );
  }
}

class _AcceptedCard extends StatelessWidget {
  const _AcceptedCard({required this.request, required this.onOpenPatients});

  final ConnectionRequest request;
  final VoidCallback onOpenPatients;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final patient = store.patientById(request.patientId);
    if (patient == null) return const SizedBox.shrink();
    final plan = store.planFor(patient.id);

    return kCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _PatientHeader(
          patient: patient,
          trailing: statusChip(
            context.tr('Connected', 'متصل'),
            K.green,
            icon: Icons.link_rounded,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          context.tr(
            'Connected ${relativeTimeLabel(request.respondedAt ?? request.requestedAt)} ago',
            'متصل من ${relativeTimeLabel(request.respondedAt ?? request.requestedAt)}',
          ),
          style: const TextStyle(fontSize: 11.5, color: K.muted),
        ),
        if (plan != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.assignment_outlined, size: 15, color: K.blue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                context.tr(
                  '${plan.titleEn} • Level ${plan.levelNumber} of ${plan.levelCount}',
                  '${plan.titleAr} • المستوى ${plan.levelNumber} من ${plan.levelCount}',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: K.text),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onOpenPatients,
          icon: const Icon(Icons.groups_rounded, size: 17),
          label: Text(context.tr('Open My Patients', 'افتح قائمة المرضى')),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
        ),
      ]),
    );
  }
}

class _RejectedCard extends StatelessWidget {
  const _RejectedCard({required this.request});

  final ConnectionRequest request;

  @override
  Widget build(BuildContext context) {
    final patient = context.watch<KhotwaStore>().patientById(request.patientId);
    if (patient == null) return const SizedBox.shrink();

    return kCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _PatientHeader(
          patient: patient,
          trailing: statusChip(
            context.tr('Rejected', 'مرفوض'),
            K.red,
            icon: Icons.close_rounded,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          request.rejectionReason == null || request.rejectionReason!.isEmpty
              ? context.tr('Rejected without a reason', 'اترفض من غير سبب')
              : context.tr('Reason: ${request.rejectionReason}',
                  'السبب: ${request.rejectionReason}'),
          style: const TextStyle(fontSize: 12, color: K.muted, height: 1.45),
        ),
      ]),
    );
  }
}

class _PatientHeader extends StatelessWidget {
  const _PatientHeader({required this.patient, required this.trailing});

  final Patient patient;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(
        radius: 22,
        backgroundColor: K.navy,
        child: Text(patient.initials,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            context.tr(patient.nameEn, patient.nameAr),
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: K.navy, fontSize: 15),
          ),
          const SizedBox(height: 2),
          Text(
            context.tr(
              '${patient.age} years • ${patient.gender == Gender.male ? 'Male' : 'Female'}',
              '${patient.age} سنة • ${patient.gender == Gender.male ? 'ذكر' : 'أنثى'}',
            ),
            style: const TextStyle(fontSize: 11.5, color: K.muted),
          ),
          const SizedBox(height: 3),
          Text(
            context.tr(patient.diagnosisEn, patient.diagnosisAr),
            style: const TextStyle(fontSize: 12, color: K.text, height: 1.35),
          ),
        ]),
      ),
      const SizedBox(width: 8),
      trailing,
    ]);
  }
}
