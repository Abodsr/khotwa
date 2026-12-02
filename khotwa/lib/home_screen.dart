import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'ai_session_screen.dart';
import 'core/khotwa_store.dart';
import 'mock_data.dart';
import 'shared/widgets/role_switcher.dart';
import 'plan_screens.dart';
import 'progress_profile_screens.dart';
import 'theme.dart';

// ------------------------------------------------------------ Main shell
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    const pages = [HomeDashboard(), PlanTab(), ProgressTab(), ProfileTab()];
    // tab 0,1 -> pages 0,1 ; tab 3,4 -> pages 2,3 (tab 2 is the AI button)
    final pageIndex = s.tab <= 1 ? s.tab : s.tab - 1;
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(s.tab), child: pages[pageIndex]),
      ),
      bottomNavigationBar: _BottomBar(
        index: s.tab,
        onTap: (i) {
          if (i == 2) {
            startAiSession(context);
          } else {
            s.setTab(i);
          }
        },
      ),
    );
  }
}

void startAiSession(BuildContext context, [Exercise? ex]) {
  final s = context.read<AppState>();
  final target = ex ?? s.nextExercise ?? s.activeExercises.last;
  Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AiSessionScreen(exercise: target)));
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget item(int i, IconData icon, IconData activeIcon, String label) {
      final sel = index == i;
      return Expanded(
        child: InkWell(
          onTap: () => onTap(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(sel ? activeIcon : icon, color: sel ? K.navy : K.muted),
                const SizedBox(height: 2),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        color: sel ? K.navy : K.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(color: K.surface, boxShadow: [
        BoxShadow(
            color: K.navy.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, -4)),
      ]),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            item(0, Icons.home_outlined, Icons.home_rounded, s.tr('Home', 'الرئيسية')),
            item(1, Icons.route_outlined, Icons.route, s.tr('My Plan', 'خطتي')),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: () => onTap(2),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [K.blue, K.navy],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: K.blue.withValues(alpha: 0.45),
                            blurRadius: 14,
                            offset: const Offset(0, 5)),
                      ],
                    ),
                    child: const Icon(Icons.videocam_rounded,
                        color: Colors.white, size: 28),
                  ),
                ),
              ),
            ),
            item(3, Icons.insights_outlined, Icons.insights, s.tr('Progress', 'التقدم')),
            item(4, Icons.person_outline, Icons.person, s.tr('Profile', 'حسابي')),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- Home tab
class HomeDashboard extends StatelessWidget {
  const HomeDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final plan = context.watch<KhotwaStore>().currentPatientPlan;
    final total = s.activeTotalCount;
    final doneToday = s.activeDoneCount;
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  s.tr('Welcome back, ${s.patient.nameEn.split(' ').first}',
                      'أهلاً بعودتك يا ${s.patient.nameAr.split(' ').first}'),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: K.navy)),
              Text(s.tr('Let\'s take today\'s step.', 'يلا نخطو خطوة النهاردة.'),
                  style: const TextStyle(color: K.muted)),
            ]),
          ),
          const RoleSwitcher(compact: true),
          const SizedBox(width: 8),
          Stack(clipBehavior: Clip.none, children: [
            IconButton.filledTonal(
              onPressed: () => showNotificationSheet(context),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            if (s.unread > 0)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                      color: K.red, shape: BoxShape.circle),
                  child: Text('${s.unread}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
        ]),
        const SizedBox(height: 20),
        // Active plan card
        kCard(
          onTap: () => s.setTab(1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(
                    s.tr(
                      plan?.titleEn ?? 'Post-ACL Knee Rehabilitation',
                      plan?.titleAr ?? 'تأهيل الركبة بعد الرباط الصليبي',
                    ),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, color: K.navy)),
              ),
              statusChip(
                  s.tr(
                    'Level ${plan?.levelNumber ?? 2} of ${plan?.levelCount ?? 3}',
                    'المستوى ${plan?.levelNumber ?? 2} من ${plan?.levelCount ?? 3}',
                  ),
                  K.blue),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: s.progress),
                    duration: const Duration(milliseconds: 900),
                    builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 10,
                        backgroundColor: K.tint,
                        color: K.blue),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('${(s.progress * 100).round()}%',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: K.navy)),
            ]),
            const SizedBox(height: 6),
            Text(s.tr('Overall Progress', 'التقدم الكلي'),
                style: const TextStyle(color: K.muted, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 16),
        // Today's session hero
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
                colors: [K.tint, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            border: Border.all(color: K.blue.withValues(alpha: 0.25)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            statusChip(s.tr('Today\'s Session', 'جلسة اليوم'), K.blue,
                icon: Icons.today),
            const SizedBox(height: 10),
            Text(
                plan != null
                    ? s.tr(
                        'Level ${plan.levelNumber} – ${plan.activeLevel.titleEn}',
                        'المستوى ${plan.levelNumber} – ${plan.activeLevel.titleAr}',
                      )
                    : s.tr('Week 3 – Lower Limb Stability',
                        'الأسبوع 3 – ثبات الطرف السفلي'),
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: K.navy)),
            const SizedBox(height: 6),
            Text(
                s.tr('$total Exercises • ${total * 5} mins',
                    '$total تمارين • ${total * 5} دقيقة'),
                style: const TextStyle(color: K.muted)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => startAiSession(context),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(s.tr('Start Session', 'ابدأ الجلسة')),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        // Stats
        Row(children: [
          _stat(context, '$doneToday/$total',
              s.tr('Exercises Today', 'تمارين اليوم'), Icons.fitness_center,
              () => s.setTab(1)),
          const SizedBox(width: 10),
          _stat(context, '${s.points}', s.tr('Total Points', 'مجموع النقاط'),
              Icons.stars_rounded, () => s.setTab(3)),
          const SizedBox(width: 10),
          _stat(context, '${s.adherence}%', s.tr('Adherence', 'الالتزام'),
              Icons.verified_outlined, () => s.setTab(3)),
        ]),
        const SizedBox(height: 16),
        // Weekly activity chart
        kCard(
          onTap: () => s.setTab(3),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(s.tr('Weekly Activity (min)', 'النشاط الأسبوعي (دقيقة)'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: K.navy)),
              ),
              Icon(s.isAr ? Icons.chevron_left : Icons.chevron_right,
                  color: K.muted),
            ]),
            const SizedBox(height: 16),
            SizedBox(height: 150, child: _activityChart(s)),
          ]),
        ),
        const SizedBox(height: 12),
      ]),
    );
  }

  Widget _stat(BuildContext context, String value, String label, IconData icon,
      VoidCallback onTap) {
    return Expanded(
      child: kCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(children: [
          Icon(icon, color: K.blue),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: K.navy)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: K.muted)),
        ]),
      ),
    );
  }

  Widget _activityChart(AppState s) {
    final days = s.isAr ? MockData.daysAr : MockData.daysEn;
    return BarChart(
      BarChartData(
        maxY: 25,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, meta) {
                final idx = v.toInt();
                if (idx < 0 || idx >= days.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(days[idx],
                      style: const TextStyle(fontSize: 10, color: K.muted)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (int i = 0; i < MockData.weeklyActivity.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: MockData.weeklyActivity[i],
                width: 16,
                color: i == 6 ? K.navy : K.blue,
                borderRadius: BorderRadius.circular(6),
              ),
            ]),
        ],
      ),
    );
  }
}

// ---------------------------------------------------- Notification sheet
void showNotificationSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: K.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetCtx) {
      return Consumer<AppState>(builder: (_, s, __) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(
                  child: Text(s.tr('Notifications', 'الإشعارات'),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: K.navy)),
                ),
                TextButton(
                    onPressed: s.markAllRead,
                    child: Text(s.tr('Mark all read', 'قراءة الكل'))),
              ]),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  for (final n in s.notifications)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: n.read ? K.bg : K.tint,
                        child: Icon(Icons.notifications_active_outlined,
                            color: n.read ? K.muted : K.blue),
                      ),
                      title: Text(s.tr(n.titleEn, n.titleAr),
                          style: TextStyle(
                              fontWeight:
                                  n.read ? FontWeight.w500 : FontWeight.w800)),
                      subtitle: Text(s.tr(n.bodyEn, n.bodyAr)),
                      trailing: Text(n.time,
                          style: const TextStyle(color: K.muted, fontSize: 12)),
                      onTap: () {
                        s.markRead(n);
                        Navigator.pop(sheetCtx);
                        s.setTab(n.targetTab);
                      },
                    ),
                ]),
              ),
            ]),
          ),
        );
      });
    },
  );
}
