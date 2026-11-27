import 'package:flutter/material.dart';

/// Width breakpoints shared by every screen.
///
/// * compact  (< 600): phones in portrait
/// * medium   (600 – 839): small tablets, large phones in landscape
/// * expanded (>= 840): tablets, tablets in landscape
class Breakpoints {
  static const double medium = 600;
  static const double expanded = 840;

  /// Max width for forms so inputs never stretch across a tablet.
  static const double form = 640;

  /// Max width for detail pages and single-column content.
  static const double content = 760;

  /// Max width for multi-column lists and dashboards.
  static const double wide = 1200;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isCompact => screenWidth < Breakpoints.medium;

  bool get isExpanded => screenWidth >= Breakpoints.expanded;
}

/// Number of card columns for a list laid out in [width].
int listColumnsFor(double width, {double minItemWidth = 340, int max = 3}) {
  final columns = (width / minItemWidth).floor();
  return columns.clamp(1, max);
}

/// Centers [child] and limits it to [maxWidth] on wide screens.
class MaxWidthBox extends StatelessWidget {
  const MaxWidthBox({
    super.key,
    this.maxWidth = Breakpoints.content,
    this.alignment = Alignment.topCenter,
    required this.child,
  });

  final double maxWidth;
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Horizontal padding that keeps content at most [maxWidth] wide and centered,
/// for use as a scroll view's padding (so the scrollbar stays at the edge).
EdgeInsets centeredPadding(
  double availableWidth, {
  double maxWidth = Breakpoints.content,
  double horizontal = 16,
  double top = 0,
  double bottom = 0,
}) {
  final side = availableWidth > maxWidth + horizontal * 2
      ? (availableWidth - maxWidth) / 2
      : horizontal;
  return EdgeInsets.fromLTRB(side, top, side, bottom);
}

/// A grid whose rows size to their tallest child instead of a fixed aspect
/// ratio, so cards never clip with long text or large system fonts.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = 12,
    this.runSpacing = 12,
  });

  final int columns;
  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      if (start > 0) rows.add(SizedBox(height: runSpacing));
      rows.add(
        GridRow(
          columns: columns,
          spacing: spacing,
          children: children.sublist(
            start,
            (start + columns).clamp(0, children.length),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// One row of a grid: equal-width cells stretched to the tallest child.
/// Missing cells (last row) are left empty so widths stay consistent.
class GridRow extends StatelessWidget {
  const GridRow({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = 12,
  });

  final int columns;
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (columns == 1 && children.length == 1) return children.first;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            Expanded(
              child: i < children.length ? children[i] : const SizedBox(),
            ),
          ],
        ],
      ),
    );
  }
}
