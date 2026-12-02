import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/khotwa_store.dart';
import '../../core/l10n.dart';
import '../../core/models/role.dart';
import '../../theme.dart';

/// One-tap switch between the patient app and the doctor console.
///
/// Both views read the same [KhotwaStore], so switching roles never logs out
/// and never loses state — it is the same session seen from the other side.
class RoleSwitcher extends StatelessWidget {
  const RoleSwitcher({super.key, this.compact = false});

  /// Icons only, for tight headers.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final role = context.select<KhotwaStore, Role>((s) => s.role);
    final store = context.read<KhotwaStore>();

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: K.tint,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: K.blue.withValues(alpha: 0.20)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _Segment(
          icon: Icons.person_outline_rounded,
          label: context.tr('Patient', 'مريض'),
          selected: role == Role.patient,
          compact: compact,
          onTap: () => store.setRole(Role.patient),
        ),
        _Segment(
          icon: Icons.medical_services_outlined,
          label: context.tr('Doctor', 'دكتور'),
          selected: role == Role.doctor,
          compact: compact,
          onTap: () => store.setRole(Role.doctor),
        ),
      ]),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? K.navy : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon,
            size: 16, color: selected ? Colors.white : K.navy),
        if (!compact) ...[
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : K.navy,
            ),
          ),
        ],
      ]),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}
