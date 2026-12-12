import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/breakpoints.dart';
import '../../core/theme/page_visuals.dart';
import 'equal_grid.dart';
import 'icon_well.dart';
import 'phone_list.dart';

class InfoField {
  const InfoField({
    required this.label,
    required this.value,
    this.icon,
    this.tone = IconTone.muted,
    this.wide = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;
  final IconTone tone;
  final bool wide;
  final VoidCallback? onTap;
}

class InfoGrid extends StatelessWidget {
  const InfoGrid({super.key, required this.fields});

  final List<InfoField> fields;

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) {
      final visible = fields.where((f) => f.value.trim().isNotEmpty).toList();
      if (visible.isEmpty) return const SizedBox.shrink();
      return DecoratedBox(
        decoration: AppColors.cardDecoration(radius: 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, thickness: 1, indent: 14, endIndent: 14, color: AppColors.border),
                _PhoneInfoRow(field: visible[i]),
              ],
            ],
          ),
        ),
      );
    }

    final rows = <Widget>[];
    final buffer = <InfoField>[];

    void flush() {
      if (buffer.isEmpty) {
        return;
      }
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 12));
      }
      rows.add(
        EqualGrid(
          minItemWidth: 200,
          gap: 12,
          children: [for (final field in buffer) _InfoCell(field: field)],
        ),
      );
      buffer.clear();
    }

    for (final field in fields) {
      if (field.wide) {
        flush();
        if (rows.isNotEmpty) {
          rows.add(const SizedBox(height: 12));
        }
        rows.add(_InfoCell(field: field));
      } else {
        buffer.add(field);
      }
    }
    flush();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _PhoneInfoRow extends StatelessWidget {
  const _PhoneInfoRow({required this.field});

  final InfoField field;

  bool _isMostlyLtr(String value) {
    return RegExp(r'^[\x00-\x7F\-_/.:#→\s]+$').hasMatch(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              field.label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Text(
              field.value.isEmpty ? '—' : field.value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 14,
                height: 1.3,
              ),
              textDirection: _isMostlyLtr(field.value) ? TextDirection.ltr : null,
            ),
          ),
        ],
      ),
    );

    if (field.onTap == null) return row;
    return InkWell(onTap: field.onTap, child: row);
  }
}

class _InfoCell extends StatelessWidget {
  const _InfoCell({required this.field});

  final InfoField field;

  bool _isMostlyLtr(String value) {
    return RegExp(r'^[\x00-\x7F\-_/.:#→\s]+$').hasMatch(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (field.icon != null) ...[
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: field.tone.background,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(field.icon, size: 14, color: field.tone.foreground),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  field.label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            field.value.isEmpty ? '—' : field.value,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 16,
              height: 1.35,
            ),
            textDirection: _isMostlyLtr(field.value) ? TextDirection.ltr : null,
          ),
        ],
      ),
    );

    if (field.onTap == null) {
      return content;
    }
    return InkWell(
      onTap: field.onTap,
      borderRadius: BorderRadius.circular(AppColors.radius),
      child: content,
    );
  }
}

class DetailBackLink extends StatelessWidget {
  const DetailBackLink({super.key, required this.label, required this.path});

  final String label;
  final String path;

  @override
  Widget build(BuildContext context) {
    if (!Breakpoints.isDesktop(context)) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: () => context.go(path),
        icon: Icon(
          Directionality.of(context) == TextDirection.rtl ? Icons.arrow_forward : Icons.arrow_back,
          size: 18,
        ),
        label: Text(label),
      ),
    );
  }
}

class DetailHero extends StatelessWidget {
  const DetailHero({
    super.key,
    required this.title,
    required this.icon,
    this.tone = IconTone.teal,
    this.subtitle,
    this.chips = const [],
    this.compact = false,
  });

  final String title;
  final IconData icon;
  final IconTone tone;
  final String? subtitle;
  final List<Widget> chips;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final phone = compact || isPhoneLayout(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconWell(
          icon: icon,
          tone: tone,
          size: phone ? IconWellSize.sm : IconWellSize.lg,
        ),
        SizedBox(width: phone ? 10 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: phone ? 17 : null,
                    ),
              ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                SizedBox(height: phone ? 4 : 6),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.teal800,
                        fontWeight: FontWeight.w600,
                        fontSize: phone ? 14 : null,
                      ),
                ),
              ],
              if (chips.isNotEmpty) ...[
                SizedBox(height: phone ? 8 : 12),
                Wrap(spacing: 8, runSpacing: 8, children: chips),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class DetailChip extends StatelessWidget {
  const DetailChip({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.inkGray),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return child;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: child,
    );
  }
}

class ResponsiveSplit extends StatelessWidget {
  const ResponsiveSplit({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint = 960,
    this.equalHeight = false,
  });

  final Widget primary;
  final Widget secondary;
  final double breakpoint;
  /// Match bottom edges via post-frame measure (no IntrinsicHeight).
  final bool equalHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primary,
              const SizedBox(height: 12),
              secondary,
            ],
          );
        }
        if (!equalHeight) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: primary),
              const SizedBox(width: 12),
              Expanded(flex: 5, child: secondary),
            ],
          );
        }
        return _MeasuredEqualHeightRow(
          primary: primary,
          secondary: secondary,
        );
      },
    );
  }
}

/// Sizes both panes to the taller natural height without [IntrinsicHeight]
/// (LayoutBuilder children report 0 intrinsic height and collapse).
class _MeasuredEqualHeightRow extends StatefulWidget {
  const _MeasuredEqualHeightRow({
    required this.primary,
    required this.secondary,
  });

  final Widget primary;
  final Widget secondary;

  @override
  State<_MeasuredEqualHeightRow> createState() =>
      _MeasuredEqualHeightRowState();
}

class _MeasuredEqualHeightRowState extends State<_MeasuredEqualHeightRow> {
  final GlobalKey _primaryKey = GlobalKey();
  final GlobalKey _secondaryKey = GlobalKey();
  double? _matchedHeight;
  double? _rowWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (_rowWidth != width) {
          _rowWidth = width;
          _matchedHeight = null;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
        final h = _matchedHeight;
        Widget pane(GlobalKey key, Widget child) {
          final content = KeyedSubtree(key: key, child: child);
          if (h == null) return content;
          return SizedBox(
            height: h,
            width: double.infinity,
            child: content,
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: pane(_primaryKey, widget.primary)),
            const SizedBox(width: 12),
            Expanded(flex: 5, child: pane(_secondaryKey, widget.secondary)),
          ],
        );
      },
    );
  }

  void _measure() {
    if (!mounted || _matchedHeight != null) return;
    final left =
        _primaryKey.currentContext?.findRenderObject() as RenderBox?;
    final right =
        _secondaryKey.currentContext?.findRenderObject() as RenderBox?;
    if (left == null || right == null || !left.hasSize || !right.hasSize) {
      return;
    }
    final next = left.size.height > right.size.height
        ? left.size.height
        : right.size.height;
    if (next <= 0) return;
    setState(() => _matchedHeight = next);
  }
}
