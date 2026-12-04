
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/khotwa_store.dart';
import '../core/l10n.dart';
import '../core/models/doctor.dart';
import '../shared/widgets/responsive_grid.dart';
import '../theme.dart';
import 'widgets/adherence_overview.dart';
import 'widgets/attention_feed.dart';
import 'widgets/doctor_code_card.dart';
import 'widgets/kpi_card.dart';
import 'widgets/level_approvals_feed.dart';
import 'widgets/plan_builder_teaser.dart';
import 'widgets/weekly_completion_chart.dart';

// ------------------------------------------------------------
// Screen 2 — the doctor's Overview.

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenRequests});

  final VoidCallback onOpenRequests;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final attention = store.attentionList();
    final approvals = store.pendingLevelApprovals;
    final days = store.weeklyCompletion();

    final width = MediaQuery.sizeOf(context).width;
    final twoColumns = width >= 1000;

    final doctorUid = (!store.isDemo && Firebase.apps.isNotEmpty)
        ? FirebaseAuth.instance.currentUser?.uid
        : null;

    final requestsStream = doctorUid == null
        ? null
        : FirebaseFirestore.instance
        .collection('doctors')
        .doc(doctorUid)
        .collection('requests')
        .snapshots();

    final charts = twoColumns
        ? Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: WeeklyCompletionChart(days: days),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: AdherenceOverview(
            adherence: store.averageAdherence,
            completion: store.averageCompletion,
            patientCount: store.connectedPatientCount,
          ),
        ),
      ],
    )
        : Column(
      children: [
        WeeklyCompletionChart(days: days),
        const SizedBox(height: 12),
        AdherenceOverview(
          adherence: store.averageAdherence,
          completion: store.averageCompletion,
          patientCount: store.connectedPatientCount,
        ),
      ],
    );

    final feeds = twoColumns
        ? Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: AttentionFeed(items: attention)),
        const SizedBox(width: 12),
        Expanded(child: LevelApprovalsFeed(items: approvals)),
      ],
    )
        : Column(
      children: [
        AttentionFeed(items: attention),
        const SizedBox(height: 12),
        LevelApprovalsFeed(items: approvals),
      ],
    );

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: requestsStream,
      builder: (context, requestSnapshot) {
        final documents = requestSnapshot.data?.docs ?? [];

        final pendingCount = documents
            .where((doc) => doc.data()['status'] == 'pending')
            .length;

        final acceptedCount = documents
            .where((doc) => doc.data()['status'] == 'accepted')
            .length;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                width >= 900 ? 24 : 16,
                20,
                width >= 900 ? 24 : 16,
                28,
              ),
              children: [
                _Greeting(attentionCount: attention.length),
                const SizedBox(height: 16),
                const DoctorCodeCard(),
                const SizedBox(height: 16),

                ResponsiveGrid(
                  children: [
                    KpiCard(
                      label: context.tr(
                        'Connected patients',
                        'مرضى متصلين',
                      ),
                      value: doctorUid == null
                          ? '0'
                          : '$acceptedCount',
                      icon: Icons.groups_rounded,
                      accent: K.navy,
                      caption: pendingCount > 0
                          ? context.tr(
                        '$pendingCount awaiting review',
                        '$pendingCount مستنيين مراجعة',
                      )
                          : context.tr(
                        'All requests answered',
                        'كل الطلبات اترد عليها',
                      ),
                    ),

                    KpiCard(
                      label: context.tr(
                        'Active treatment plans',
                        'خطط علاج نشطة',
                      ),
                      value: '${store.activePlanCount}',
                      icon: Icons.assignment_turned_in_rounded,
                      accent: K.blue,
                      caption: context.tr(
                        'One per connected patient',
                        'خطة لكل مريض متصل',
                      ),
                    ),

                    KpiCard(
                      label: context.tr(
                        'Completed sessions',
                        'جلسات مكتملة',
                      ),
                      value: '${store.completedSessionsThisWeek}',
                      icon: Icons.check_circle_outline_rounded,
                      accent: K.green,
                      caption: context.tr(
                        'This week',
                        'الأسبوع ده',
                      ),
                    ),

                    KpiCard(
                      label: context.tr(
                        'Pending requests',
                        'طلبات اتصال معلّقة',
                      ),
                      value: doctorUid == null
                          ? '0'
                          : '$pendingCount',
                      icon: Icons.person_add_alt_1_rounded,
                      accent: K.amber,
                      caption: context.tr(
                        'Tap to review',
                        'اضغط للمراجعة',
                      ),
                      onTap: onOpenRequests,
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                charts,
                const SizedBox(height: 16),
                feeds,
                const SizedBox(height: 16),

                _QuickActions(
                  onOpenRequests: onOpenRequests,
                  pendingRequestCount: pendingCount,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------
// Greeting

class _Greeting extends StatelessWidget {
  const _Greeting({required this.attentionCount});

  final int attentionCount;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final doctor = store.doctor;

    final wide = MediaQuery.sizeOf(context).width >= 700;

    final today = formatLongDate(
      DateTime.now(),
      ar: context.isArabic,
    );

    final subtitle = attentionCount == 0
        ? context.tr(
      '$today • Everyone is on track',
      '$today • كل المرضى ماشيين كويس',
    )
        : context.tr(
      '$today • $attentionCount patients need your attention',
      '$today • $attentionCount مرضى محتاجين متابعتك',
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'Welcome back, ${_shortName(doctor, context.isArabic)}',
            'أهلاً بعودتك يا ${_shortName(doctor, true)}',
          ),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: K.navy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12.5,
            color: K.muted,
          ),
        ),
      ],
    );

    return Row(
      children: [
        Expanded(child: text),
        if (wide) ...[
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () => showPlanBuilderTeaser(context),
            icon: const Icon(Icons.add_rounded, size: 19),
            label: Text(
              context.tr(
                'Create treatment plan',
                'إنشاء خطة علاج',
              ),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
          ),
        ],
      ],
    );
  }

  String _shortName(Doctor doctor, bool ar) {
    final full = ar ? doctor.fullNameAr : doctor.fullNameEn;
    final parts = full.split(' ');
    return parts.take(2).join(' ');
  }
}

// ------------------------------------------------------------
// Quick Actions

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onOpenRequests,
    required this.pendingRequestCount,
  });

  final VoidCallback onOpenRequests;
  final int pendingRequestCount;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 700;

    final create = FilledButton.icon(
      onPressed: () => showPlanBuilderTeaser(context),
      icon: const Icon(Icons.add_rounded, size: 19),
      label: Text(
        context.tr(
          'Create treatment plan',
          'إنشاء خطة علاج',
        ),
      ),
      style: FilledButton.styleFrom(
        minimumSize: Size(0, narrow ? 48 : 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    );

    final review = OutlinedButton.icon(
      onPressed: onOpenRequests,
      icon: const Icon(
        Icons.person_add_alt_1_rounded,
        size: 18,
      ),
      label: Text(
        context.tr(
          'Review $pendingRequestCount requests',
          'راجع $pendingRequestCount طلب',
        ),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: Size(0, narrow ? 48 : 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    );

    return kCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'Quick actions',
              'إجراءات سريعة',
            ),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: K.navy,
            ),
          ),
          const SizedBox(height: 12),

          if (narrow) ...[
            create,
            const SizedBox(height: 10),
            review,
          ] else
            Row(
              children: [
                create,
                const SizedBox(width: 12),
                review,
                const Spacer(),
                Text(
                  context.tr(
                    'Plans push to the patient app on publish',
                    'الخطط بتوصل لتطبيق المريض وقت النشر',
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: K.muted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
