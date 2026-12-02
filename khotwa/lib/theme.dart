import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class K {
  static const navy = Color(0xFF102B50);
  static const blue = Color(0xFF3979B9);
  static const tint = Color(0xFFEAF2FA);
  static const bg = Color(0xFFF4F6F9);
  static const surface = Color(0xFFFFFFFF);
  static const green = Color(0xFF16A34A);
  static const amber = Color(0xFFD97706);
  static const red = Color(0xFFDC2626);
  static const text = Color(0xFF1E293B);
  static const muted = Color(0xFF64748B);
}

ThemeData buildTheme(bool ar) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: K.navy,
      primary: K.navy,
      secondary: K.blue,
      surface: K.surface,
      error: K.red,
    ),
    scaffoldBackgroundColor: K.bg,
  );
  final tt = (ar
          ? GoogleFonts.cairoTextTheme(base.textTheme)
          : GoogleFonts.interTextTheme(base.textTheme))
      .apply(bodyColor: K.text, displayColor: K.text);
  return base.copyWith(
    textTheme: tt,
    appBarTheme: AppBarTheme(
      backgroundColor: K.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: K.navy,
      titleTextStyle: tt.titleLarge?.copyWith(
          color: K.navy, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: K.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: K.navy,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: K.blue),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: K.surface,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: K.blue, width: 2)),
    ),
  );
}

/// Rounded white card with soft shadow. Tappable when [onTap] is given.
Widget kCard({
  required Widget child,
  EdgeInsets padding = const EdgeInsets.all(16),
  VoidCallback? onTap,
  Color color = K.surface,
  Color? borderColor,
}) {
  return Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: borderColor == null ? null : Border.all(color: borderColor),
      boxShadow: [
        BoxShadow(
            color: K.navy.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5)),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

Widget statusChip(String label, Color color, {IconData? icon}) {
  // A chip sits in Wraps and in Rows that can be tight on a phone or in
  // Arabic, so its label shrinks with an ellipsis instead of overflowing the
  // row. When the chip is inside a horizontally unbounded row it keeps its
  // natural width.
  return LayoutBuilder(builder: (context, constraints) {
    final bounded = constraints.maxWidth.isFinite;
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
          color: color, fontWeight: FontWeight.w700, fontSize: 12),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
        ],
        if (bounded) Flexible(child: text) else text,
      ]),
    );
  });
}

class KhotwaLogo extends StatelessWidget {
  final double size;
  final bool light;
  const KhotwaLogo({super.key, this.size = 84, this.light = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: light ? Colors.white : K.navy,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
              color: K.navy.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Icon(Icons.directions_walk_rounded,
          color: light ? K.navy : Colors.white, size: size * 0.55),
    );
  }
}
