import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../theme.dart';

/// The dashboard's primary CTA opens this until Step 4 lands.
///
/// It states plainly what is not built yet and what the store already supports,
/// so nobody mistakes a teaser for a broken button.
Future<void> showPlanBuilderTeaser(BuildContext context) {
  final steps = [
    (
      context.tr('Plan details & patient', 'بيانات الخطة والمريض'),
      context.tr('Title, description, start date, weekly schedule days.',
          'العنوان، الوصف، تاريخ البداية، وأيام الجدول الأسبوعي.'),
    ),
    (
      context.tr('Levels & exercises', 'المستويات والتمارين'),
      context.tr('Add, rename, reorder and delete levels; add from the library.',
          'إضافة وإعادة تسمية وترتيب وحذف المستويات؛ وإضافة تمارين من المكتبة.'),
    ),
    (
      context.tr('Exercise library', 'مكتبة التمارين'),
      context.tr('Searchable by body part, built-in demo videos, request a new one.',
          'بحث حسب جزء الجسم، فيديوهات جاهزة، وطلب تمرين جديد.'),
    ),
    (
      context.tr('Parameters & points', 'البارامترات والنقاط'),
      context.tr('Sets, reps, order, and the points the patient will earn.',
          'المجموعات والتكرارات والترتيب والنقاط اللي المريض هيكسبها.'),
    ),
    (
      context.tr('Progression & publish', 'التقدم والنشر'),
      context.tr('Automatic or doctor-approval unlocking, then publish.',
          'فتح تلقائي أو بموافقة الدكتور، وبعدين النشر.'),
    ),
  ];

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: K.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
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
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 18),
              Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: K.tint, borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.assignment_add, color: K.blue, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr('Create treatment plan', 'إنشاء خطة علاج'),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: K.navy),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Text(
                context.tr(
                  'The five-step builder is Step 4 of this build. Publishing already works in the shared store: a plan pushed here appears in the patient\'s My Plan immediately.',
                  'مُنشئ الخطة بخمس خطوات هو الخطوة 4 في الشغل ده. النشر شغال بالفعل في الـ store المشترك: الخطة اللي بتتنشر بتظهر في "خطتي" عند المريض فورًا.',
                ),
                style: const TextStyle(
                    fontSize: 12.5, color: K.muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: K.navy, shape: BoxShape.circle),
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(steps[i].$1,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: K.navy)),
                          const SizedBox(height: 2),
                          Text(steps[i].$2,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  color: K.muted,
                                  height: 1.4)),
                        ],
                      ),
                    ),
                  ]),
                ),
              const SizedBox(height: 6),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetContext),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46)),
                child: Text(context.tr('Back to dashboard', 'رجوع للوحة التحكم')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
