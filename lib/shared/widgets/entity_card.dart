import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';
import 'icon_well.dart';
import 'phone_list.dart';

class EntityFact {
  const EntityFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class EntityCard extends StatelessWidget {
  const EntityCard({
    super.key,
    required this.title,
    this.subtitle,
    this.meta = const [],
    this.facts = const [],
    this.icon,
    this.leading,
    this.tone = IconTone.teal,
    this.trailing,
    this.footer,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final List<String> meta;
  final List<EntityFact> facts;
  final IconData? icon;
  final Widget? leading;
  final IconTone tone;
  final Widget? trailing;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) {
      return _PhoneEntityCard(
        title: title,
        subtitle: subtitle,
        meta: meta,
        facts: facts,
        icon: icon,
        leading: leading,
        tone: tone,
        trailing: trailing,
        footer: footer,
        onTap: onTap,
      );
    }

    final leadingWidget =
        leading ??
        (icon == null
            ? null
            : IconWell(icon: icon!, tone: tone, size: IconWellSize.sm));
    final lines = [
      if (subtitle != null && subtitle!.trim().isNotEmpty) subtitle!.trim(),
      ...meta.map((line) => line.trim()).where(_hasText),
    ];
    final visibleFacts = [
      for (final fact in facts)
        if (_hasText(fact.value)) fact,
    ];

    final body = Padding(
      padding: EdgeInsets.fromLTRB(14, 14, 14, footer == null && visibleFacts.isEmpty ? 14 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leadingWidget != null) ...[
                leadingWidget,
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final line in lines)
              Padding(
                padding: EdgeInsetsDirectional.only(start: icon == null ? 0 : 42, bottom: 2),
                child: Text(
                  line,
                  style: const TextStyle(
                    color: AppColors.muted,
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
              ),
          ],
          if (visibleFacts.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 6),
            for (final fact in visibleFacts) _FactRow(fact: fact),
          ],
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(onTap: onTap, child: body),
          if (footer != null) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
              child: footer,
            ),
          ],
        ],
      ),
    );
  }
}

class _PhoneEntityCard extends StatelessWidget {
  const _PhoneEntityCard({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.facts,
    required this.icon,
    required this.leading,
    required this.tone,
    required this.trailing,
    required this.footer,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final List<String> meta;
  final List<EntityFact> facts;
  final IconData? icon;
  final Widget? leading;
  final IconTone tone;
  final Widget? trailing;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final leadingWidget = leading ??
        (icon == null
            ? null
            : _PhoneLeadingIcon(icon: icon!, tone: tone));
    final visibleFacts = [
      for (final fact in facts)
        if (_hasText(fact.value)) fact,
    ];
    final subtitleTrim = subtitle?.trim();
    final hasSubtitle = subtitleTrim != null && subtitleTrim.isNotEmpty;
    final metaLines = meta.map((line) => line.trim()).where(_hasText).toList();

    // Prefer human content over raw IDs when facts exist and no subtitle.
    final String primary;
    final String? caption;
    final String secondary;
    if (hasSubtitle) {
      primary = title.trim();
      caption = null;
      secondary = [
        subtitleTrim,
        ...metaLines.take(1),
        ...visibleFacts.take(1).map((f) => f.value.trim()),
      ].where(_hasText).take(1).join();
    } else if (visibleFacts.isNotEmpty) {
      caption = title.trim();
      primary = visibleFacts.first.value.trim();
      secondary = [
        ...visibleFacts.skip(1).take(2).map((f) => f.value.trim()),
        ...metaLines.take(1),
      ].where(_hasText).join(' · ');
    } else {
      primary = title.trim();
      caption = null;
      secondary = metaLines.take(2).join(' · ');
    }

    final status = trailing == null
        ? null
        : IconTheme.merge(
            data: const IconThemeData(size: 14),
            child: DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              child: trailing!,
            ),
          );

    final quietAction = footer == null
        ? null
        : Theme(
            data: phoneQuietActionTheme(context),
            child: footer!,
          );

    return Material(
      color: AppColors.white,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (leadingWidget != null) ...[
                  leadingWidget,
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (caption != null && caption.isNotEmpty) ...[
                        Text(
                          caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                            letterSpacing: 0.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        primary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          height: 1.25,
                          color: AppColors.ink,
                        ),
                      ),
                      if (secondary.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          secondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                      ],
                      if (quietAction != null) ...[
                        const SizedBox(height: 2),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: quietAction,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                if (status != null) ...[
                  status,
                  const SizedBox(width: 2),
                ],
                if (onTap != null)
                  Icon(
                    phoneChevronOf(context),
                    size: 20,
                    color: AppColors.muted.withValues(alpha: 0.75),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneLeadingIcon extends StatelessWidget {
  const _PhoneLeadingIcon({required this.icon, required this.tone});

  final IconData icon;
  final IconTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 15, color: tone.foreground),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.fact});

  final EntityFact fact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.tealSoft,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(fact.icon, size: 14, color: AppColors.teal800),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              fact.label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 7,
            child: Text(
              fact.value.trim(),
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _hasText(String value) {
  final text = value.trim();
  return text.isNotEmpty && text != '—' && text != '-';
}
