import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lays tiles in equal columns. Tiles in the same row share a height, and a
/// short last row keeps the same tile width instead of stretching leftovers.
class EqualGrid extends StatelessWidget {
  const EqualGrid({
    super.key,
    required this.children,
    this.minItemWidth = 220,
    this.gap = 16,
    this.maxColumns,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double gap;
  final int? maxColumns;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite || width <= 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0) SizedBox(height: gap),
                children[index],
              ],
            ],
          );
        }
        var columns = math.max(1, (width / minItemWidth).floor());
        if (maxColumns != null) {
          columns = math.min(columns, maxColumns!);
        }
        columns = math.min(columns, children.length);

        // Prefer a column count that divides the child count evenly when the
        // natural pick would leave a single orphan on the last row.
        if (children.length > columns && children.length % columns == 1 && columns > 1) {
          for (var candidate = columns - 1; candidate >= 1; candidate--) {
            if (children.length % candidate != 1 || candidate == 1) {
              columns = candidate;
              break;
            }
          }
        }

        final tileWidth =
            (width - gap * (columns - 1)) / columns;
        final rows = <Widget>[];
        for (var index = 0; index < children.length; index += columns) {
          final end = math.min(index + columns, children.length);
          final count = end - index;
          if (rows.isNotEmpty) {
            rows.add(SizedBox(height: gap));
          }
          if (count == columns) {
            rows.add(
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var slot = 0; slot < columns; slot++) ...[
                      if (slot > 0) SizedBox(width: gap),
                      Expanded(child: children[index + slot]),
                    ],
                  ],
                ),
              ),
            );
          } else {
            // Incomplete last row: fixed tile width, start-aligned (no orphan stretch).
            rows.add(
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var slot = 0; slot < count; slot++) ...[
                      if (slot > 0) SizedBox(width: gap),
                      SizedBox(
                        width: tileWidth,
                        child: children[index + slot],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}
