import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/treatment_plan.dart';
import '../../theme.dart';

/// Opens the small plan editor behind the profile's "Edit plan" button.
///
/// It edits what belongs to the plan header — title, weekly schedule and the
/// progression rule — and pushes a "plan updated" alert to the patient. Levels
/// and exercises are built by the plan builder in Step 4.
Future<void> showEditPlanSheet(
  BuildContext context, {
  required String patientId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: K.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _EditPlanSheet(patientId: patientId),
  );
}

class _EditPlanSheet extends StatefulWidget {
  const _EditPlanSheet({required this.patientId});

  final String patientId;

  @override
  State<_EditPlanSheet> createState() => _EditPlanSheetState();
}

class _EditPlanSheetState extends State<_EditPlanSheet> {
  late final TextEditingController _titleEn;
  late final TextEditingController _titleAr;
  late Set<int> _days;
  late ProgressionRule _rule;

  @override
  void initState() {
    super.initState();
    final plan = context.read<KhotwaStore>().planFor(widget.patientId);
    _titleEn = TextEditingController(text: plan?.titleEn ?? '');
    _titleAr = TextEditingController(text: plan?.titleAr ?? '');
    _days = Set<int>.from(plan?.scheduleDays ?? const {1, 3, 5});
    _rule = plan?.progressionRule ?? ProgressionRule.doctorApproval;
  }

  @override
  void dispose() {
    _titleEn.dispose();
    _titleAr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _titleEn.text.trim().isNotEmpty && _days.isNotEmpty;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            22,
            12,
            22,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: K.navy.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('Edit treatment plan', 'تعديل خطة العلاج'),
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: context.tr('Close', 'إغلاق'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'Changes reach the patient app as soon as you save.',
                  'التغييرات بتوصل تطبيق المريض أول ما تحفظ.',
                ),
                style: const TextStyle(fontSize: 11.5, color: K.muted),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _titleEn,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.tr('Plan title (English)', 'اسم الخطة (إنجليزي)'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleAr,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.tr('Plan title (Arabic)', 'اسم الخطة (عربي)'),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                context.tr('Weekly schedule', 'الجدول الأسبوعي'),
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: K.navy),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                    _DayChip(
                      label: _dayLabel(day, context.isArabic),
                      selected: _days.contains(day),
                      onTap: () => setState(() {
                        if (_days.contains(day)) {
                          _days.remove(day);
                        } else {
                          _days.add(day);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                context.tr('Level progression', 'تقدم المستويات'),
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: K.navy),
              ),
              const SizedBox(height: 8),
              for (final rule in ProgressionRule.values) ...[
                _RuleTile(
                  title: context.tr(rule.labelEn, rule.labelAr),
                  subtitle: rule == ProgressionRule.doctorApproval
                      ? context.tr(
                          'The next level stays locked until you approve it.',
                          'المستوى اللي بعده بيفضل مقفول لحد ما توافق.',
                        )
                      : context.tr(
                          'The next level unlocks as soon as the patient finishes this one.',
                          'المستوى اللي بعده بيتفتح أول ما المريض يخلص الحالي.',
                        ),
                  selected: _rule == rule,
                  onTap: () => setState(() => _rule = rule),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: K.tint.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 16, color: K.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr(
                          'Adding, reordering or removing levels and exercises comes with the plan builder (Step 4).',
                          'إضافة أو ترتيب أو حذف المستويات والتمارين بييجي مع منشئ الخطة (الخطوة 4).',
                        ),
                        style: const TextStyle(
                            fontSize: 11, color: K.muted, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      child: Text(context.tr('Cancel', 'إلغاء')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: canSave ? _save : null,
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      child: Text(context.tr('Save changes', 'حفظ التعديلات')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    final store = context.read<KhotwaStore>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    store.updatePlanSettings(
      patientId: widget.patientId,
      titleEn: _titleEn.text,
      titleAr: _titleAr.text,
      scheduleDays: _days,
      progressionRule: _rule,
    );
    navigator.pop();
    messenger.showSnackBar(SnackBar(
      content: Text(context.tr(
        'Plan updated — the patient app shows "Treatment plan updated by doctor"',
        'الخطة اتحدثت — تطبيق المريض بيظهر "تم تحديث خطة العلاج بواسطة الدكتور"',
      )),
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _dayLabel(int day, bool ar) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const arDays = ['إثن', 'ثلا', 'أربع', 'خمي', 'جمع', 'سبت', 'أحد'];
    return (ar ? arDays : en)[day - 1];
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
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
      color: selected ? K.navy : K.bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? K.navy : K.navy.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : K.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? K.tint.withValues(alpha: 0.8) : K.bg,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? K.blue.withValues(alpha: 0.5)
                  : K.navy.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: selected ? K.blue : K.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: K.muted, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
