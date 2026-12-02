import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/exercise_library.dart';
import '../../core/models/treatment_plan.dart';
import '../../mock_data.dart';
import '../../shared/widgets/empty_state.dart';
import '../../theme.dart';
import 'edit_plan_sheet.dart';
import 'plan_builder_teaser.dart';

/// Reads the language once, outside build. Event handlers must not listen to
/// providers, so snackbar copy is translated through this instead of
/// `context.tr`, which watches.
String _trNow(BuildContext context, String en, String ar) =>
    context.read<AppState>().isAr ? ar : en;

/// Tab 1 of the patient profile — the active treatment plan.
///
/// Shows every level with its exercises, sets and reps, plus the three doctor
/// actions the brief asks for: edit the plan, pause or resume it, and approve
/// the next level when the patient finished one that needs approval.
class ActivePlanTab extends StatelessWidget {
  const ActivePlanTab({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final plan = store.planFor(patientId);
    final horizontal = MediaQuery.sizeOf(context).width >= 900 ? 24.0 : 16.0;

    if (plan == null) {
      return ListView(
        padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 28),
        children: [
          EmptyState(
            icon: Icons.assignment_outlined,
            title: context.tr('No treatment plan yet', 'مفيش خطة علاج بعد'),
            message: context.tr(
              'Build the first plan for this patient. It appears in their My Plan screen the moment you publish it.',
              'اعمل أول خطة للمريض ده. هتظهر في شاشة خطتي عنده أول ما تنشرها.',
            ),
            action: FilledButton.icon(
              onPressed: () => showPlanBuilderTeaser(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(context.tr('Create treatment plan', 'إنشاء خطة علاج')),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 28),
      children: [
        if (plan.awaitingLevelApproval) ...[
          _ApprovalBanner(plan: plan),
          const SizedBox(height: 12),
        ],
        _PlanSummary(plan: plan),
        const SizedBox(height: 12),
        _PlanActions(patientId: patientId, plan: plan),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Levels', 'المستويات'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: K.navy),
              ),
            ),
            statusChip(
              context.tr(
                '${plan.levelCount} levels • ${plan.levels.fold<int>(0, (sum, level) => sum + level.exercises.length)} exercises',
                '${plan.levelCount} مستويات • ${plan.levels.fold<int>(0, (sum, level) => sum + level.exercises.length)} تمرين',
              ),
              K.muted,
              icon: Icons.stairs_rounded,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < plan.levels.length; i++) ...[
          _LevelCard(plan: plan, levelIndex: i),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        Text(
          context.tr(
            'Adding or removing levels and exercises from the library happens in the plan builder (Step 4). Editing here changes the title, the weekly schedule and the progression rule.',
            'إضافة أو حذف المستويات والتمارين من المكتبة بيحصل في منشئ الخطة (الخطوة 4). التعديل هنا بيغيّر اسم الخطة والجدول الأسبوعي وقاعدة التقدم.',
          ),
          style: const TextStyle(fontSize: 11, color: K.muted, height: 1.45),
        ),
      ],
    );
  }
}

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.plan});

  final TreatmentPlan plan;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final statusColor = switch (plan.status) {
      PlanStatus.active => K.blue,
      PlanStatus.paused => K.amber,
      PlanStatus.completed => K.green,
      PlanStatus.draft => K.muted,
    };

    return kCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(plan.titleEn, plan.titleAr),
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(plan.descriptionEn, plan.descriptionAr),
                      style: const TextStyle(
                          fontSize: 12, color: K.muted, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              statusChip(
                context.tr(plan.status.labelEn, plan.status.labelAr),
                statusColor,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              statusChip(
                context.tr(
                  'Level ${plan.levelNumber} of ${plan.levelCount}',
                  'المستوى ${plan.levelNumber} من ${plan.levelCount}',
                ),
                K.navy,
                icon: Icons.stairs_rounded,
              ),
              statusChip(
                ar ? plan.scheduleLabelAr() : plan.scheduleLabelEn(),
                K.blue,
                icon: Icons.calendar_month_rounded,
              ),
              statusChip(
                context.tr(
                  plan.progressionRule == ProgressionRule.doctorApproval
                      ? 'Doctor approval'
                      : 'Auto unlock',
                  plan.progressionRule == ProgressionRule.doctorApproval
                      ? 'بموافقة الدكتور'
                      : 'فتح تلقائي',
                ),
                plan.progressionRule == ProgressionRule.doctorApproval
                    ? K.amber
                    : K.green,
                icon: plan.progressionRule == ProgressionRule.doctorApproval
                    ? Icons.verified_user_outlined
                    : Icons.bolt_rounded,
              ),
              statusChip(
                context.tr(
                  'Started ${formatShortDate(plan.startDate, ar: ar)}',
                  'بدأت ${formatShortDate(plan.startDate, ar: true)}',
                ),
                K.muted,
                icon: Icons.flag_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: plan.completion,
                    minHeight: 8,
                    backgroundColor: K.tint,
                    color: plan.completion >= 1 ? K.green : K.blue,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                percentLabel(plan.completion),
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: K.navy),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanActions extends StatelessWidget {
  const _PlanActions({required this.patientId, required this.plan});

  final String patientId;
  final TreatmentPlan plan;

  @override
  Widget build(BuildContext context) {
    final paused = plan.isPaused;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: () => showEditPlanSheet(context, patientId: patientId),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(context.tr('Edit plan', 'تعديل الخطة')),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => _togglePause(context, paused),
          icon: Icon(
            paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            size: 18,
          ),
          label: Text(paused
              ? context.tr('Resume plan', 'استئناف الخطة')
              : context.tr('Pause plan', 'إيقاف الخطة مؤقتًا')),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            foregroundColor: paused ? K.green : K.amber,
            side: BorderSide(color: paused ? K.green : K.amber),
          ),
        ),
        if (plan.awaitingLevelApproval)
          FilledButton.icon(
            onPressed: () => approveNextLevel(context, patientId),
            icon: const Icon(Icons.lock_open_rounded, size: 18),
            label: Text(context.tr(
              'Approve Level ${plan.levelNumber + 1}',
              'اعتمد المستوى ${plan.levelNumber + 1}',
            )),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
      ],
    );
  }

  void _togglePause(BuildContext context, bool paused) {
    final store = context.read<KhotwaStore>();
    final messenger = ScaffoldMessenger.of(context);
    if (paused) {
      store.resumePlan(patientId);
    } else {
      store.pausePlan(patientId);
    }
    messenger.showSnackBar(SnackBar(
      content: Text(
        paused
            ? _trNow(
                context,
                'Plan resumed — the patient app is active again',
                'الخطة رجعت شغالة — تطبيق المريض بقى نشط تاني',
              )
            : _trNow(
                context,
                'Plan paused — the patient app shows it paused and the patient was notified',
                'الخطة اتوقفت مؤقتًا — تطبيق المريض بيظهرها متوقفة والمريض اتبعتله إشعار',
              ),
      ),
      behavior: SnackBarBehavior.floating,
    ));
  }
}

/// Approves the finished level and unlocks the next one on the patient side.
void approveNextLevel(BuildContext context, String patientId) {
  final store = context.read<KhotwaStore>();
  final messenger = ScaffoldMessenger.of(context);
  final plan = store.planFor(patientId);
  if (plan == null || !plan.awaitingLevelApproval) return;

  final approved = plan.levelNumber;
  final next = plan.levelNumber + 1;
  final finishesPlan = !plan.hasNextLevel;

  store.approveLevel(patientId);

  messenger.showSnackBar(SnackBar(
    content: Text(
      finishesPlan
          ? _trNow(
              context,
              'Level $approved approved — the plan is now complete on the patient app',
              'تم اعتماد المستوى $approved — الخطة اكتملت في تطبيق المريض',
            )
          : _trNow(
              context,
              'Level $approved approved — Level $next is unlocked on the patient app',
              'تم اعتماد المستوى $approved — المستوى $next اتفتح في تطبيق المريض',
            ),
    ),
    behavior: SnackBarBehavior.floating,
  ));
}

class _ApprovalBanner extends StatelessWidget {
  const _ApprovalBanner({required this.plan});

  final TreatmentPlan plan;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final next = plan.levelNumber + 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: K.amber.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: K.amber.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_top_rounded, color: K.amber, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                    'Level ${plan.levelNumber} is waiting for your approval',
                    'المستوى ${plan.levelNumber} مستني موافقتك',
                  ),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: K.navy,
                      fontSize: 14),
                ),
              ),
              statusChip(
                context.tr(
                  '${percentLabel(store.accuracyFor(plan.patientId))} form',
                  'دقة ${percentLabel(store.accuracyFor(plan.patientId))}',
                ),
                K.green,
                icon: Icons.insights_rounded,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'The patient finished every exercise in this level. Approving unlocks Level $next in their app; the next level stays locked until you do.',
              'المريض خلص كل تمارين المستوى ده. الموافقة بتفتح المستوى $next في تطبيقه، ولحد ما توافق المستوى اللي بعده بيفضل مقفول.',
            ),
            style: const TextStyle(fontSize: 12, color: K.muted, height: 1.45),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => approveNextLevel(context, plan.patientId),
            icon: const Icon(Icons.lock_open_rounded, size: 18),
            label: Text(
              plan.hasNextLevel
                  ? context.tr('Approve & unlock Level $next',
                      'اعتمد وافتح المستوى $next')
                  : context.tr('Approve & complete plan', 'اعتمد واقفل الخطة'),
            ),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.plan, required this.levelIndex});

  final TreatmentPlan plan;
  final int levelIndex;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final level = plan.levels[levelIndex];
    final isActive = levelIndex == plan.activeLevelIndex;
    final isDone = levelIndex < plan.activeLevelIndex;
    final isLocked = levelIndex > plan.activeLevelIndex;
    final awaiting = isActive && plan.awaitingLevelApproval;

    final accent = isDone
        ? K.green
        : awaiting
            ? K.amber
            : isActive
                ? K.blue
                : K.muted;

    final statusLabel = isDone
        ? context.tr('Completed', 'مكتمل')
        : awaiting
            ? context.tr('Awaiting your approval', 'مستني موافقتك')
            : isActive
                ? context.tr('Active', 'نشط')
                : context.tr('Locked', 'مقفول');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: K.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive || awaiting
              ? accent.withValues(alpha: 0.45)
              : K.navy.withValues(alpha: 0.07),
          width: isActive || awaiting ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: K.navy.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: isDone
                    ? const Icon(Icons.check_rounded, size: 18, color: K.green)
                    : isLocked
                        ? const Icon(Icons.lock_outline_rounded,
                            size: 16, color: K.muted)
                        : Text(
                            '${levelIndex + 1}',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: accent,
                                fontSize: 13),
                          ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(level.titleEn, level.titleAr),
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: K.navy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(
                        '${level.exercises.length} exercises • ${level.totalReps} reps per session',
                        '${level.exercises.length} تمارين • ${level.totalReps} تكرار في الجلسة',
                      ),
                      style:
                          const TextStyle(fontSize: 11, color: K.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              statusChip(statusLabel, accent),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < level.exercises.length; i++)
            _ExerciseRow(
              plan: plan,
              exercise: level.exercises[i],
              library: store.libraryExercise(level.exercises[i].libraryId),
              showDone: isDone || isActive,
              muted: isLocked,
              isLast: i == level.exercises.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.plan,
    required this.exercise,
    required this.library,
    required this.showDone,
    required this.muted,
    required this.isLast,
  });

  final TreatmentPlan plan;
  final PlanExercise exercise;
  final LibraryExercise? library;
  final bool showDone;
  final bool muted;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final done = showDone && plan.completedExerciseIds.contains(exercise.id);
    final name = library == null
        ? exercise.libraryId
        : context.tr(library!.nameEn, library!.nameAr);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(color: K.navy.withValues(alpha: 0.06)),
              ),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 17,
            color: done ? K.green : K.navy.withValues(alpha: 0.18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: muted ? K.muted : K.text,
                  ),
                ),
                if (library != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    context.tr(library!.focusEn, library!.focusAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10.5, color: K.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          statusChip(
            prescriptionLabel(exercise.sets, exercise.reps),
            muted ? K.muted : K.navy,
          ),
          const SizedBox(width: 6),
          Text(
            pointsLabel(exercise.points),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: muted ? K.muted : K.blue,
            ),
          ),
        ],
      ),
    );
  }
}
