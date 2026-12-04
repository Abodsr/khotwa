import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'ai_session_screen.dart';
import 'mock_data.dart';
import 'theme.dart';

// -------------------------------------------------------------- Plan tab
class PlanTab extends StatelessWidget {
  const PlanTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Text(s.tr('My Treatment Plan', 'خطة علاجي'),
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800, color: K.navy)),
        const SizedBox(height: 4),
        Text(
            s.tr('Post-ACL Knee Rehabilitation • ${MockData.doctorName}',
                'تأهيل الركبة بعد الرباط الصليبي • ${MockData.doctorNameAr}'),
            style: const TextStyle(color: K.muted)),
        const SizedBox(height: 20),
        _level1(s),
        _connector(K.green),
        _level2(context, s),
        _connector(K.muted),
        _level3(context, s),
      ]),
    );
  }

  Widget _connector(Color c) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(width: 3, height: 22, color: c.withValues(alpha: 0.4)),
        ),
      );

  Widget _level1(AppState s) {
    return kCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: ThemeData(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: const CircleAvatar(
              backgroundColor: K.green,
              child: Icon(Icons.check, color: Colors.white)),
          title: Text(s.tr('Level 1 • Foundations', 'المستوى 1 • الأساسيات'),
              style: const TextStyle(fontWeight: FontWeight.w800, color: K.navy)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: statusChip(s.tr('Completed', 'مكتمل'), K.green)),
          ),
          children: [
            for (final e in MockData.level1)
              ListTile(
                leading: const Icon(Icons.check_circle, color: K.green),
                title: Text(s.tr(e[0], e[1])),
                trailing: Text(e[2], style: const TextStyle(color: K.muted)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _level2(BuildContext context, AppState s) {
    final submitted = s.levelSubmitted;
    return kCard(
      borderColor: K.blue,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
              backgroundColor: submitted ? K.amber : K.blue,
              child: Icon(submitted ? Icons.hourglass_top : Icons.play_arrow,
                  color: Colors.white)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.tr('Level 2 • Stability', 'المستوى 2 • الثبات'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: K.navy, fontSize: 16)),
              const SizedBox(height: 4),
              submitted
                  ? statusChip(
                      s.tr('Submitted for Doctor Approval', 'تم الإرسال لموافقة الدكتور'),
                      K.amber,
                      icon: Icons.schedule)
                  : statusChip(s.tr('Active', 'نشط'), K.blue),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        for (final e in MockData.exercises) _exerciseRow(context, s, e),
      ]),
    );
  }

  Widget _exerciseRow(BuildContext context, AppState s, Exercise e) {
    final done = s.done.contains(e.id);
    final color = done ? K.green : K.amber;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: kCard(
        color: K.bg,
        padding: const EdgeInsets.all(12),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => ExerciseDetailScreen(exercise: e))),
        child: Row(children: [
          Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
              color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.tr(e.nameEn, e.nameAr),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                  s.tr('${e.sets} sets • ${e.reps} reps • +${e.points} pts',
                      '${e.sets} مجموعات • ${e.reps} تكرارات • +${e.points} نقطة'),
                  style: const TextStyle(color: K.muted, fontSize: 12)),
            ]),
          ),
          statusChip(done ? s.tr('Done', 'تم') : s.tr('Pending', 'معلّق'), color),
        ]),
      ),
    );
  }

  Widget _level3(BuildContext context, AppState s) {
    return Opacity(
      opacity: 0.85,
      child: kCard(
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(s.tr('Level 3 unlocks after your doctor approves Level 2.',
              'المستوى 3 بيتفتح بعد ما دكتورك يوافق على المستوى 2.')),
        )),
        child: Row(children: [
          CircleAvatar(
              backgroundColor: Colors.grey.shade300,
              child: const Icon(Icons.lock, color: K.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.tr('Level 3 • Return to Sport', 'المستوى 3 • العودة للرياضة'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: K.muted)),
              const SizedBox(height: 4),
              Text(
                  s.tr('Requires Doctor Approval after Level 2 completion',
                      'يحتاج موافقة الدكتور بعد إتمام المستوى 2'),
                  style: const TextStyle(color: K.muted, fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------ Exercise details
class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;
  const ExerciseDetailScreen({super.key, required this.exercise});
  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat(reverse: true);
  bool _playing = true;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final e = widget.exercise;
    final steps = s.isAr ? e.stepsAr : e.stepsEn;
    return Scaffold(
      appBar: AppBar(title: Text(s.tr(e.nameEn, e.nameAr))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 230,
            color: K.tint,
            child: Stack(children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => CustomPaint(
                    painter: SkeletonPainter(
                        t: Curves.easeInOut.transform(_c.value),
                        color: K.blue,
                        dark: false),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: statusChip(s.tr('Demo video guide', 'فيديو توضيحي'), K.navy,
                    icon: Icons.ondemand_video),
              ),
              Positioned(
                right: 12,
                bottom: 8,
                child: IconButton.filled(
                  onPressed: _toggle,
                  style: IconButton.styleFrom(backgroundColor: K.navy),
                  icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          _pill(Icons.repeat, '${e.reps} ${s.tr('Reps', 'تكرار')}'),
          const SizedBox(width: 8),
          _pill(Icons.layers, '${e.sets} ${s.tr('Sets', 'مجموعات')}'),
          const SizedBox(width: 8),
          _pill(Icons.stars, '+${e.points} ${s.tr('pts', 'نقطة')}'),
        ]),
        const SizedBox(height: 16),
        Text(s.tr(e.focusEn, e.focusAr),
            style: const TextStyle(color: K.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        Text(s.tr('Instructions', 'التعليمات'),
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: K.navy)),
        const SizedBox(height: 10),
        for (int i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                  radius: 13,
                  backgroundColor: K.navy,
                  child: Text('${i + 1}',
                      style: const TextStyle(color: Colors.white, fontSize: 12))),
              const SizedBox(width: 10),
              Expanded(child: Text(steps[i], style: const TextStyle(height: 1.45))),
            ]),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AiSessionScreen(exercise: e))),
          icon: const Icon(Icons.videocam_rounded),
          label: Text(s.tr('Start AI Exercise', 'ابدأ التمرين بالذكاء الاصطناعي')),
        ),
      ]),
    );
  }

  Widget _pill(IconData i, String t) => Expanded(
        child: kCard(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [
            Icon(i, color: K.blue, size: 20),
            const SizedBox(height: 4),
            Text(t,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: K.navy, fontSize: 13)),
          ]),
        ),
      );
}
