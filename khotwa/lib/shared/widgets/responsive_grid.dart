import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lays children out in equal-width columns and equal-height rows.
///
/// Cards in a row stretch to the tallest one, so KPI cards line up instead of
/// jumping when one label wraps to two lines.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 220,
    this.maxColumns = 4,
    this.spacing = 12,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : minItemWidth * children.length + spacing;
      final columns =
          math.max(1, math.min(maxColumns, (width / minItemWidth).floor()));

      final rows = <Widget>[];
      for (var start = 0; start < children.length; start += columns) {
        final slice = children.sublist(
            start, math.min(start + columns, children.length));
        rows.add(Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : spacing),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < columns; i++) ...[
                  if (i > 0) SizedBox(width: spacing),
                  Expanded(
                    child: i < slice.length ? slice[i] : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ));
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
    });
  }
}
