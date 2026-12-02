import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../theme.dart';

/// The doctor's unique code, front and centre: copy it, share it, and a short
/// reminder of how a patient uses it during registration.
class DoctorCodeCard extends StatelessWidget {
  const DoctorCodeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final doctor = context.watch<KhotwaStore>().doctor;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: K.blue.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.vpn_key_rounded, size: 17, color: K.blue),
          ),
          const SizedBox(width: 10),
          Text(
            context.tr('Your doctor code', 'كود الدكتور بتاعك'),
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: K.navy, fontSize: 14),
          ),
        ]),
        const SizedBox(height: 12),
        Text(
          doctor.code,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 34,
            height: 1.1,
            letterSpacing: 3,
            fontWeight: FontWeight.w800,
            color: K.navy,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            'Patients enter this code on the "Connect to your doctor" screen after they sign up.',
            'المريض بيكتب الكود ده في شاشة "اتصل بدكتورك" بعد ما يسجل.',
          ),
          style: const TextStyle(color: K.muted, height: 1.45, fontSize: 12.5),
        ),
      ],
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => _copy(context, doctor.code),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: Text(context.tr('Copy code', 'انسخ الكود')),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _share(context, doctor.code),
          icon: const Icon(Icons.ios_share_rounded, size: 18),
          label: Text(context.tr('Share code', 'شارك الكود')),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
        ),
      ],
    );

    return kCard(
      color: K.tint,
      padding: const EdgeInsets.all(20),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: details),
                const SizedBox(width: 20),
                SizedBox(width: 190, child: actions),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                const SizedBox(height: 16),
                actions,
              ],
            ),
    );
  }

  Future<void> _copy(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(context.tr('Code $code copied', 'تم نسخ الكود $code')),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _share(BuildContext context, String code) {
    final message = context.tr(
      'Connect with me on Khotwa. Enter my doctor code $code in the app to get your treatment plan.',
      'اتصل بي على خطوة. اكتب كود الدكتور $code في التطبيق وتستلم خطة العلاج.',
    );
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: K.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('Share your code', 'شارك الكود بتاعك'),
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: K.navy),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'Send this message to a patient. They enter the code once and land in your requests.',
                  'ابعت الرسالة دي للمريض. بيكتب الكود مرة واحدة ويظهر في طلباتك.',
                ),
                style: const TextStyle(color: K.muted, height: 1.45, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              kCard(
                color: K.bg,
                child: Text(message,
                    style: const TextStyle(height: 1.5, color: K.text)),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: message));
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(context.tr('Invite message copied',
                        'تم نسخ رسالة الدعوة')),
                    behavior: SnackBarBehavior.floating,
                  ));
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(context.tr('Copy invite message', 'انسخ رسالة الدعوة')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
