import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/khotwa_store.dart';
import '../core/l10n.dart';
import '../shared/widgets/empty_state.dart';
import '../theme.dart';
import 'widgets/active_plan_tab.dart';
import 'widgets/analytics_tab.dart';
import 'widgets/patient_profile_header.dart';
import 'widgets/session_history_tab.dart';

/// Screen 4b — the detailed patient profile.
///
/// One summary header over three tabs: the active treatment plan (with the
/// doctor actions), the session and exercise history, and the progress
/// analytics. Every value is read from the shared store, so approving a level
/// or pausing a plan here lands on the patient app immediately.
class PatientProfileScreen extends StatelessWidget {
  const PatientProfileScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final patient = store.patientById(patientId);
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 900 ? 24.0 : 16.0;

    if (patient == null) {
      return Scaffold(
        backgroundColor: K.bg,
        appBar: AppBar(backgroundColor: K.surface),
        body: EmptyState(
          icon: Icons.person_off_outlined,
          title: context.tr('Patient not found', 'المريض مش موجود'),
          message: context.tr(
            'This patient is no longer on your roster.',
            'المريض ده مش في قائمتك.',
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: K.bg,
        appBar: AppBar(
          backgroundColor: K.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: context.tr('Back to patients', 'رجوع للمرضى'),
          ),
          title: Text(
            context.tr(patient.nameEn, patient.nameAr),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w800, color: K.navy),
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: K.navy,
            unselectedLabelColor: K.muted,
            indicatorColor: K.navy,
            indicatorWeight: 3,
            dividerColor: Colors.transparent,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            unselectedLabelStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: [
              Tab(text: context.tr('Active plan', 'الخطة النشطة')),
              Tab(text: context.tr('Session history', 'سجل الجلسات')),
              Tab(text: context.tr('Progress analytics', 'تحليلات التقدم')),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              children: [
                Padding(
                  padding:
                      EdgeInsets.fromLTRB(horizontal, 16, horizontal, 0),
                  child: PatientProfileHeader(patient: patient),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    children: [
                      ActivePlanTab(patientId: patientId),
                      SessionHistoryTab(patientId: patientId),
                      AnalyticsTab(patientId: patientId),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
