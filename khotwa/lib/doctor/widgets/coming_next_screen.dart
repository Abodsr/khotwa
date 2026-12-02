import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../theme.dart';

/// Honest placeholder for a doctor screen that belongs to a later step.
class ComingNextScreen extends StatelessWidget {
  const ComingNextScreen({
    super.key,
    required this.icon,
    required this.titleEn,
    required this.titleAr,
    required this.summaryEn,
    required this.summaryAr,
    required this.featuresEn,
    required this.featuresAr,
    required this.stepLabel,
    this.onBack,
  });

  final IconData icon;
  final String titleEn;
  final String titleAr;
  final String summaryEn;
  final String summaryAr;
  final List<String> featuresEn;
  final List<String> featuresAr;

  /// e.g. "Step 3".
  final String stepLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final features = context.isArabic ? featuresAr : featuresEn;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: kCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        color: K.tint,
                        borderRadius: BorderRadius.circular(13)),
                    child: Icon(icon, color: K.blue, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        statusChip('$stepLabel • ${context.tr('next', 'التالي')}',
                            K.amber),
                        const SizedBox(height: 6),
                        Text(
                          context.tr(titleEn, titleAr),
                          style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: K.navy),
                        ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                Text(
                  context.tr(summaryEn, summaryAr),
                  style: const TextStyle(
                      color: K.muted, height: 1.5, fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                for (final feature in features)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 16, color: K.blue),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(feature,
                            style: const TextStyle(
                                fontSize: 12.5, height: 1.45, color: K.text)),
                      ),
                    ]),
                  ),
                const SizedBox(height: 8),
                if (onBack != null)
                  OutlinedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: Text(context.tr('Back to overview', 'رجوع للنظرة العامة')),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
