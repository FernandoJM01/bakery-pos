import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// A white panel with a title, as the till's other screens use.
class AdminPanel extends StatelessWidget {
  const AdminPanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surfaceCard,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.surfaceHighlight),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        Padding(padding: padding.copyWith(top: 0), child: child),
      ],
    ),
  );
}

/// A big figure with its label.
class AdminStat extends StatelessWidget {
  const AdminStat({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.color,
    this.valueKey,
  });

  final String label;
  final String value;
  final String? sub;
  final Color? color;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surfaceCard,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.surfaceHighlight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
        ),
        Text(
          value,
          key: valueKey,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        if (sub != null)
          Text(
            sub!,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
      ],
    ),
  );
}

/// A name and a figure on one row, with an optional bar behind.
class AdminBarRow extends StatelessWidget {
  const AdminBarRow({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    this.share = 0,
  });

  final String label;
  final String value;
  final String? sub;

  /// 0 to 1: how long the bar is.
  final double share;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (sub != null) ...[
              Text(sub!, style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(width: 12),
            ],
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: share.clamp(0, 1),
            minHeight: 6,
            backgroundColor: AppColors.surfaceElevated,
            color: AppColors.primaryAmber,
          ),
        ),
      ],
    ),
  );
}
