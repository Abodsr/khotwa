
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'mock_data.dart';
import 'theme.dart';

// ---------------------------------------------------------- Progress tab

class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();

    final days = s.isAr ? MockData.daysAr : MockData.daysEn;
    final sessionPts = (s.points - 450);

    final items = [
      [
        Icons.fitness_center,
        s.tr('Exercises completed', 'تمارين مكتملة'),
        300 + sessionPts
      ],
      [
        Icons.gps_fixed,
        s.tr('Accuracy bonus', 'مكافأة الدقة'),
        80
      ],
      [
        Icons.local_fire_department,
        s.tr('Streak bonus', 'مكافأة الاستمرارية'),
        50
      ],
      [
        Icons.flag,
        s.tr('Level 1 completion', 'إتمام المستوى 1'),
        20
      ],
    ];

    final pct = (s.progress * 100).round();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            s.tr('My Progress', 'تقدمي'),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: K.navy,
            ),
          ),
          const SizedBox(height: 16),
          kCard(
            child: Row(
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: s.progress),
                    duration: const Duration(milliseconds: 1000),
                    builder: (_, v, __) => Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: v,
                            strokeWidth: 12,
                            backgroundColor: K.tint,
                            color: K.blue,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '${(v * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: K.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.tr('Overall Recovery', 'التعافي الكلي'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: K.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.tr(
                          'You are $pct% through Post-ACL rehabilitation. Keep it up!',
                          'أنت وصلت $pct% في تأهيل ما بعد الرباط. كمّل!',
                        ),
                        style: const TextStyle(
                          color: K.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          kCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.tr('Total Points', 'مجموع النقاط'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: K.navy,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const Icon(Icons.stars_rounded, color: K.amber),
                    const SizedBox(width: 4),
                    Text(
                      '${s.points}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: K.navy,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                for (final it in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          it[0] as IconData,
                          color: K.blue,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(it[1] as String),
                        ),
                        Text(
                          '+${it[2]}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: K.green,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          kCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.tr('Weekly Accuracy', 'الدقة الأسبوعية'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: K.navy,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 190,
                  child: LineChart(
                    LineChartData(
                      minY: 50,
                      maxY: 100,
                      minX: 0,
                      maxX: 6,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 10,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: Colors.grey.shade200,
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            interval: 10,
                            getTitlesWidget: (v, m) => Text(
                              '${v.toInt()}%',
                              style: const TextStyle(
                                fontSize: 10,
                                color: K.muted,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            getTitlesWidget: (v, m) => Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                days[v.toInt()],
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: K.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (int i = 0;
                            i < MockData.weeklyAccuracy.length;
                            i++)
                              FlSpot(
                                i.toDouble(),
                                MockData.weeklyAccuracy[i],
                              ),
                          ],
                          isCurved: true,
                          color: K.blue,
                          barWidth: 4,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: K.blue.withValues(alpha: 0.12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- Profile tab


class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final patient = s.patient;
    final user = (!s.store.isDemo && Firebase.apps.isNotEmpty)
        ? FirebaseAuth.instance.currentUser
        : null;

    // Patient information from the Store, with Firebase Auth fallback.
    final storedName = s.isAr ? patient.nameAr : patient.nameEn;
    final userName = (user?.displayName?.trim().isNotEmpty == true)
        ? user!.displayName!.trim()
        : storedName.trim().isNotEmpty
        ? storedName.trim()
        : 'User';

    final userEmail = user?.email ?? patient.email;

    final initials = userName.trim().isNotEmpty
        ? userName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((e) => e[0])
        .join()
        .toUpperCase()
        : 'U';

    // Build demographic information without showing fake defaults.
    final details = <String>[];

    if (patient.age > 0) {
      details.add(
        s.isAr ? '${patient.age} سنة' : '${patient.age} years',
      );
    }

    final genderName = patient.gender.name;
    if (genderName == 'male') {
      details.add(s.tr('Male', 'ذكر'));
    } else if (genderName == 'female') {
      details.add(s.tr('Female', 'أنثى'));
    }

    final diagnosis = s.isAr
        ? patient.diagnosisAr.trim()
        : patient.diagnosisEn.trim();

    if (diagnosis.isNotEmpty) {
      details.add(diagnosis);
    }

    final patientDetails = details.isEmpty
        ? s.tr('Personal information not added yet',
        'لم تتم إضافة البيانات الشخصية بعد')
        : details.join(' • ');

    // Show a doctor as connected only after actual approval.
    final connectionStatus = s.store.currentConnectionStatus?.name;
    final isConnected = connectionStatus == 'accepted';
    final isPending = connectionStatus == 'pending';
    final isRejected = connectionStatus == 'rejected';

    final doctor = s.store.doctor;
    final doctorName =
    s.isAr ? doctor.fullNameAr : doctor.fullNameEn;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            s.tr('Profile', 'حسابي'),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: K.navy,
            ),
          ),
          const SizedBox(height: 16),

          // Patient information.
          kCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: K.navy,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: K.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        patientDetails,
                        style: const TextStyle(
                          color: K.muted,
                          fontSize: 12,
                        ),
                      ),
                      if (userEmail.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          userEmail,
                          style: const TextStyle(
                            color: K.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Connected doctor / connection status.
          if (isConnected)
            kCard(
              onTap: () => _doctorSheet(context, s),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: K.tint,
                    child: Icon(
                      Icons.medical_services,
                      color: K.blue,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.tr('Connected Doctor', 'الدكتور المتصل'),
                          style: const TextStyle(
                            color: K.muted,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          doctorName.isNotEmpty
                              ? doctorName
                              : s.tr('Doctor', 'الدكتور'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: K.navy,
                          ),
                        ),
                        if (doctor.code.isNotEmpty)
                          Text(
                            doctor.code,
                            style: const TextStyle(
                              color: K.blue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  statusChip(
                    s.tr('Connected', 'متصل'),
                    K.green,
                    icon: Icons.link,
                  ),
                ],
              ),
            )
          else
            kCard(
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: K.tint,
                    child: Icon(
                      Icons.medical_services,
                      color: K.blue,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.tr('Doctor Connection', 'الاتصال بالدكتور'),
                          style: const TextStyle(
                            color: K.navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isPending
                              ? s.tr(
                            'Your request is waiting for approval',
                            'طلب الاتصال في انتظار موافقة الدكتور',
                          )
                              : isRejected
                              ? s.tr(
                            'Your connection request was rejected',
                            'تم رفض طلب الاتصال',
                          )
                              : s.tr(
                            'You are not connected to a doctor yet',
                            'لم يتم الاتصال بدكتور حتى الآن',
                          ),
                          style: const TextStyle(
                            color: K.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isPending)
                    statusChip(
                      s.tr('Pending', 'قيد الانتظار'),
                      K.amber,
                      icon: Icons.schedule,
                    )
                  else if (isRejected)
                    statusChip(
                      s.tr('Rejected', 'مرفوض'),
                      K.red,
                      icon: Icons.close,
                    )
                  else
                    const Icon(
                      Icons.link_off,
                      color: K.muted,
                    ),
                ],
              ),
            ),

          const SizedBox(height: 14),

          // Settings.
          kCard(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.reminderOn,
                  onChanged: s.setReminder,
                  title: Text(
                    s.tr('Daily reminder', 'تذكير يومي'),
                  ),
                  secondary: const Icon(
                    Icons.alarm,
                    color: K.blue,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: s.reminderOn,
                  leading: const Icon(
                    Icons.access_time,
                    color: K.blue,
                  ),
                  title: Text(
                    s.tr('Reminder time', 'وقت التذكير'),
                  ),
                  trailing: Text(
                    s.reminderTime.format(context),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onTap: s.reminderOn
                      ? () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: s.reminderTime,
                    );
                    if (t != null) {
                      s.setReminderTime(t);
                    }
                  }
                      : null,
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.translate,
                        color: K.blue,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          s.tr('Language', 'اللغة'),
                        ),
                      ),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('EN'),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('عربي'),
                          ),
                        ],
                        selected: {s.isAr},
                        onSelectionChanged: (v) {
                          s.setLang(v.first);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Reset Demo is available only in demo mode.
          if (s.store.isDemo) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(
                      s.tr('Reset demo?', 'إعادة ضبط العرض؟'),
                    ),
                    content: Text(
                      s.tr(
                        'This restores all demo data and returns to onboarding.',
                        'ده هيرجّع كل بيانات العرض ويرجعك للبداية.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx, false);
                        },
                        child: Text(
                          s.tr('Cancel', 'إلغاء'),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx, true);
                        },
                        child: Text(
                          s.tr('Reset', 'إعادة ضبط'),
                        ),
                      ),
                    ],
                  ),
                );

                if (ok == true) {
                  s.resetDemo();
                }
              },
              icon: const Icon(Icons.restart_alt),
              label: Text(
                s.tr('Reset Demo', 'إعادة ضبط العرض'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _doctorSheet(BuildContext context, AppState s) {
    final doctor = s.store.doctor;
    final doctorName =
    s.isAr ? doctor.fullNameAr : doctor.fullNameEn;
    final doctorSpecialty =
    s.isAr ? doctor.specialtyAr : doctor.specialtyEn;
    final doctorClinic =
    s.isAr ? doctor.clinicAr : doctor.clinicEn;

    showModalBottomSheet(
      context: context,
      backgroundColor: K.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 36,
                backgroundColor: K.tint,
                child: Icon(
                  Icons.medical_services,
                  color: K.blue,
                  size: 36,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                doctorName.isNotEmpty
                    ? doctorName
                    : s.tr('Doctor', 'الدكتور'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: K.navy,
                ),
              ),
              if (doctorSpecialty.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  doctorSpecialty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: K.muted),
                ),
              ],
              if (doctorClinic.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  doctorClinic,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: K.muted),
                ),
              ],
              if (doctor.code.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '${s.tr('Doctor Code', 'كود الدكتور')}: ${doctor.code}',
                  style: const TextStyle(
                    color: K.blue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    s.tr('Close', 'إغلاق'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

