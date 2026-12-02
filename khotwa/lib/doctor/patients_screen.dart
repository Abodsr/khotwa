import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/khotwa_store.dart';
import '../core/l10n.dart';
import '../core/models/patient.dart';
import '../shared/widgets/empty_state.dart';
import '../theme.dart';
import 'patient_profile_screen.dart';
import 'widgets/patient_card.dart';

/// Which slice of the roster is showing.
enum PatientFilter { all, active, needsAttention, paused }

extension PatientFilterLabel on PatientFilter {
  String labelEn(int count) => switch (this) {
        PatientFilter.all => 'All ($count)',
        PatientFilter.active => 'Active ($count)',
        PatientFilter.needsAttention => 'Needs attention ($count)',
        PatientFilter.paused => 'Paused plan ($count)',
      };

  String labelAr(int count) => switch (this) {
        PatientFilter.all => 'الكل ($count)',
        PatientFilter.active => 'نشط ($count)',
        PatientFilter.needsAttention => 'محتاج متابعة ($count)',
        PatientFilter.paused => 'خطة متوقفة ($count)',
      };
}

/// Screen 4 — My Patients.
///
/// Search plus the four filters the brief asks for, and a card per patient that
/// opens the detailed profile. Everything reads the shared store, so a plan
/// paused on the profile shows as paused here straight away.
class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final TextEditingController _search = TextEditingController();
  PatientFilter _filter = PatientFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 900 ? 24.0 : 16.0;
    final patients = _filtered(store);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('My Patients', 'المرضى'),
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: K.navy),
                        ),
                      ),
                      statusChip(
                        context.tr(
                          '${store.connectedPatientCount} connected',
                          '${store.connectedPatientCount} متصل',
                        ),
                        K.navy,
                        icon: Icons.groups_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'Everyone who accepted your code ${store.doctor.code}. Tap a patient for their plan, session history and analytics.',
                      'كل اللي قبلوا كودك ${store.doctor.code}. اضغط على أي مريض تشوف خطته وسجل جلساته وتحليلاته.',
                    ),
                    style: const TextStyle(
                        fontSize: 12.5, color: K.muted, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  _SearchField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    onClear: () {
                      _search.clear();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filter in PatientFilter.values) ...[
                          _FilterChip(
                            label: context.tr(
                              filter.labelEn(_countFor(store, filter)),
                              filter.labelAr(_countFor(store, filter)),
                            ),
                            selected: _filter == filter,
                            onTap: () => setState(() => _filter = filter),
                          ),
                          if (filter != PatientFilter.values.last)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            Expanded(
              child: patients.isEmpty
                  ? _emptyState(context, store)
                  : LayoutBuilder(builder: (context, constraints) {
                      final twoColumns = constraints.maxWidth >= 980;
                      final cardWidth = twoColumns
                          ? (constraints.maxWidth -
                                  horizontal * 2 -
                                  12) /
                              2
                          : constraints.maxWidth - horizontal * 2;
                      return ListView(
                        padding:
                            EdgeInsets.fromLTRB(horizontal, 0, horizontal, 28),
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final patient in patients)
                                SizedBox(
                                  width: cardWidth,
                                  child: PatientCard(
                                    patient: patient,
                                    onOpen: () => _openProfile(patient),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    }),
            ),
          ],
        ),
      ),
    );
  }

  void _openProfile(Patient patient) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PatientProfileScreen(patientId: patient.id),
    ));
  }

  int _countFor(KhotwaStore store, PatientFilter filter) {
    final roster = store.connectedPatients;
    switch (filter) {
      case PatientFilter.all:
        return roster.length;
      case PatientFilter.active:
        return roster
            .where((p) => store.planFor(p.id)?.isActive ?? false)
            .length;
      case PatientFilter.needsAttention:
        return roster.where((p) => store.needsAttention(p.id)).length;
      case PatientFilter.paused:
        return roster.where((p) => store.isPlanPaused(p.id)).length;
    }
  }

  List<Patient> _filtered(KhotwaStore store) {
    final query = _search.text.trim().toLowerCase();
    final result = store.connectedPatients.where((patient) {
      final plan = store.planFor(patient.id);
      switch (_filter) {
        case PatientFilter.all:
          break;
        case PatientFilter.active:
          if (plan?.isActive != true) return false;
        case PatientFilter.needsAttention:
          if (!store.needsAttention(patient.id)) return false;
        case PatientFilter.paused:
          if (plan?.isPaused != true) return false;
      }
      if (query.isEmpty) return true;

      final haystack = [
        patient.nameEn,
        patient.nameAr,
        patient.diagnosisEn,
        patient.diagnosisAr,
        plan?.titleEn ?? '',
        plan?.titleAr ?? '',
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();

    result.sort((a, b) => a.nameEn.compareTo(b.nameEn));
    return result;
  }

  Widget _emptyState(BuildContext context, KhotwaStore store) {
    if (store.connectedPatientCount == 0) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: context.tr('No patients yet', 'مفيش مرضى لسه'),
        message: context.tr(
          'Accept a connection request and the patient appears here with their plan.',
          'اقبل طلب اتصال والمريض هيظهر هنا مع خطته.',
        ),
      );
    }
    if (_search.text.trim().isNotEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: context.tr('No patient matches that search',
            'مفيش مريض مطابق للبحث ده'),
        message: context.tr(
          'Try a name, a diagnosis or a plan title.',
          'جرّب اسم أو تشخيص أو اسم خطة.',
        ),
        action: OutlinedButton(
          onPressed: () {
            _search.clear();
            setState(() {});
          },
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
          child: Text(context.tr('Clear search', 'امسح البحث')),
        ),
      );
    }
    return EmptyState(
      icon: Icons.filter_alt_off_rounded,
      title: context.tr('Nothing in this filter', 'مفيش حاجة في الفلتر ده'),
      message: context.tr(
        'Switch back to All to see the whole roster.',
        'ارجع لـ الكل عشان تشوف كل المرضى.',
      ),
      action: OutlinedButton(
        onPressed: () => setState(() => _filter = PatientFilter.all),
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
        child: Text(context.tr('Show all patients', 'اعرض كل المرضى')),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: context.tr(
            'Search by name, diagnosis or plan', 'ابحث بالاسم أو التشخيص أو الخطة'),
        prefixIcon: const Icon(Icons.search_rounded, color: K.muted),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip: context.tr('Clear', 'امسح'),
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? K.navy : K.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? K.navy : K.navy.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : K.navy,
            ),
          ),
        ),
      ),
    );
  }
}
