import 'package:flutter/material.dart';

import '../../theme.dart';

/// One number the doctor checks every morning, with the trend that explains it.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.caption,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final String? caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return kCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: accent),
            ),
            const Spacer(),
            if (onTap != null)
              const Icon(Icons.arrow_outward_rounded, size: 15, color: K.muted),
          ]),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800, color: K.navy),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                fontSize: 12, color: K.muted, height: 1.3),
          ),
          if (caption != null) ...[
            const SizedBox(height: 6),
            Text(
              caption!,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: accent),
            ),
          ],
        ],
      ),
    );
  }
}
