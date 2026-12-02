import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/khotwa_store.dart';
import '../core/l10n.dart';
import '../mock_data.dart';
import '../theme.dart';
import '../shared/widgets/role_switcher.dart';
import 'connection_requests_screen.dart';
import 'dashboard_screen.dart';
import 'patients_screen.dart';
import 'widgets/coming_next_screen.dart';
import 'widgets/doctor_notifications_sheet.dart';

/// The doctor experience shell.
///
/// Desktop and tablet get a persistent navigation rail, phones get a bottom
/// navigation bar — the same four destinations and the same live data.
class DoctorShell extends StatefulWidget {
  const DoctorShell({super.key, this.initialIndex = 0});

  /// Which destination opens first; used by the web demo deep link.
  final int initialIndex;

  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  late int _index = widget.initialIndex.clamp(0, 3);

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final extended = width >= 1280;
    final pending = store.pendingRequestCount;

    final pages = <Widget>[
      DashboardScreen(onOpenRequests: () => _select(1)),
      ConnectionRequestsScreen(onOpenPatients: () => _select(2)),
      const PatientsScreen(),
      ComingNextScreen(
        icon: Icons.event_note_rounded,
        stepLabel: 'Step 6',
        titleEn: 'Sessions & schedule',
        titleAr: 'الجلسات والجدول',
        summaryEn:
            'Every scheduled session across patients, filtered by upcoming, completed, missed and interrupted.',
        summaryAr:
            'كل الجلسات المقررة لكل المرضى، مفلترة حسب القادمة والمكتملة والفائتة والمتوقفة.',
        featuresEn: const [
          'Clear separation of plan, level and session',
          'Upcoming / Completed / Missed / Interrupted filters',
          'Notifications centre for alerts and approvals',
        ],
        featuresAr: const [
          'فصل واضح بين الخطة والمستوى والجلسة',
          'فلاتر: قادمة / مكتملة / فائتة / متوقفة',
          'مركز إشعارات للتنبيهات والاعتمادات',
        ],
        onBack: () => _select(0),
      ),
    ];

    final body = IndexedStack(index: _index, children: pages);
    final headerHeight = 64 + MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: K.bg,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(headerHeight),
        child: _DoctorHeader(
          onOpenNotifications: () => showDoctorNotificationsSheet(context),
        ),
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _select,
                extended: extended,
                minExtendedWidth: 216,
                labelType: extended
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                backgroundColor: K.surface,
                indicatorColor: K.tint,
                selectedIconTheme: const IconThemeData(color: K.navy, size: 22),
                unselectedIconTheme:
                    const IconThemeData(color: K.muted, size: 22),
                selectedLabelTextStyle: const TextStyle(
                    color: K.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5),
                unselectedLabelTextStyle:
                    const TextStyle(color: K.muted, fontSize: 12.5),
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: KhotwaLogo(size: extended ? 40 : 34),
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.space_dashboard_outlined),
                    selectedIcon: const Icon(Icons.space_dashboard_rounded),
                    label: Text(context.tr('Overview', 'نظرة عامة')),
                  ),
                  NavigationRailDestination(
                    icon: _Badged(
                        count: pending,
                        child: const Icon(Icons.person_add_alt_1_outlined)),
                    selectedIcon: _Badged(
                        count: pending,
                        child: const Icon(Icons.person_add_alt_1_rounded)),
                    label: Text(context.tr('Requests', 'الطلبات')),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.groups_outlined),
                    selectedIcon: const Icon(Icons.groups_rounded),
                    label: Text(context.tr('Patients', 'المرضى')),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.event_note_outlined),
                    selectedIcon: const Icon(Icons.event_note_rounded),
                    label: Text(context.tr('Sessions', 'الجلسات')),
                  ),
                ],
              ),
              VerticalDivider(
                  width: 1, thickness: 1, color: K.navy.withValues(alpha: 0.06)),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              backgroundColor: K.surface,
              indicatorColor: K.tint,
              height: 68,
              labelBehavior:
                  NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.space_dashboard_outlined),
                  selectedIcon: const Icon(Icons.space_dashboard_rounded),
                  label: context.tr('Overview', 'نظرة عامة'),
                ),
                NavigationDestination(
                  icon: _Badged(
                      count: pending,
                      child: const Icon(Icons.person_add_alt_1_outlined)),
                  selectedIcon: _Badged(
                      count: pending,
                      child: const Icon(Icons.person_add_alt_1_rounded)),
                  label: context.tr('Requests', 'الطلبات'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.groups_outlined),
                  selectedIcon: const Icon(Icons.groups_rounded),
                  label: context.tr('Patients', 'المرضى'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.event_note_outlined),
                  selectedIcon: const Icon(Icons.event_note_rounded),
                  label: context.tr('Sessions', 'الجلسات'),
                ),
              ],
            ),
    );
  }
}

class _DoctorHeader extends StatelessWidget {
  const _DoctorHeader({required this.onOpenNotifications});

  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KhotwaStore>();
    final doctor = store.doctor;
    final unread = store.unreadDoctorNotifications;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 640;

    return Material(
      color: K.surface,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(color: K.navy.withValues(alpha: 0.06))),
          ),
          child: Row(children: [
            CircleAvatar(
              radius: compact ? 17 : 20,
              backgroundColor: K.navy,
              child: Text(
                doctor.initials,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 12 : 14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(doctor.fullNameEn, doctor.fullNameAr),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: K.navy),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 1),
                    Text(
                      context.tr(doctor.specialtyEn, doctor.specialtyAr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 11, color: K.muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            RoleSwitcher(compact: width < 820),
            const SizedBox(width: 6),
            _LangChip(compact: compact),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onOpenNotifications,
              tooltip: context.tr('Notifications', 'الإشعارات'),
              icon: Stack(clipBehavior: Clip.none, children: [
                const Icon(Icons.notifications_none_rounded, color: K.navy),
                if (unread > 0)
                  Positioned(
                    top: -3,
                    right: -4,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 15),
                      decoration: const BoxDecoration(
                          color: K.red, shape: BoxShape.circle),
                      child: Text(
                        '$unread',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return TextButton(
      onPressed: state.toggleLang,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 34),
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
        foregroundColor: K.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: K.blue.withValues(alpha: 0.35)),
        ),
      ),
      child: Text(
        state.isAr ? 'EN' : 'عربي',
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

class _Badged extends StatelessWidget {
  const _Badged({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return child;
    return Badge.count(
      count: count,
      backgroundColor: K.red,
      textColor: Colors.white,
      child: child,
    );
  }
}
