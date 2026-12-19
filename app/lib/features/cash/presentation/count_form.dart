import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/cash_totals.dart';

/// Counting a drawer by denomination, with the total as it adds up. It knows
/// nothing about what the drawer should hold, so a blind close stays blind.
///
/// Each bill or coin has − and + buttons for counting piece by piece, and a
/// field to type how many when there are a lot.
class CountForm extends StatefulWidget {
  const CountForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    this.busy = false,
  });

  final String submitLabel;
  final ValueChanged<Map<int, int>> onSubmit;
  final bool busy;

  @override
  State<CountForm> createState() => _CountFormState();
}

/// Bills are $20 and up; the rest are coins.
const _smallestBillCents = 2000;
const _maxPieces = 99999;

class _CountFormState extends State<CountForm> {
  final _fields = {
    for (final d in denominationsCents) d: TextEditingController(),
  };

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  int _pieces(int d) => int.tryParse(_fields[d]!.text) ?? 0;

  Map<int, int> get _count => {
    for (final d in denominationsCents)
      if (_pieces(d) > 0) d: _pieces(d),
  };

  void _step(int d, int by) {
    final next = (_pieces(d) + by).clamp(0, _maxPieces);
    setState(() => _fields[d]!.text = next == 0 ? '' : '$next');
  }

  void _clear() => setState(() {
    for (final c in _fields.values) {
      c.clear();
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final count = _count;
    final bills = [
      for (final d in denominationsCents)
        if (d >= _smallestBillCents) d,
    ];
    final coins = [
      for (final d in denominationsCents)
        if (d < _smallestBillCents) d,
    ];

    Widget group(String title, List<int> values) => LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= 760 ? 2 : 1;
        final width =
            (box.maxWidth - AppDimensions.paddingMedium * (columns - 1)) /
            columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppDimensions.paddingSmall),
            Wrap(
              spacing: AppDimensions.paddingMedium,
              runSpacing: AppDimensions.paddingSmall,
              children: [
                for (final d in values)
                  SizedBox(
                    width: width,
                    child: _DenominationRow(
                      cents: d,
                      controller: _fields[d]!,
                      onStep: (by) => _step(d, by),
                      onChanged: () => setState(() {}),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );

    final submit = SizedBox(
      height: AppDimensions.largeTouchTarget,
      child: FilledButton(
        key: const Key('count-submit'),
        onPressed: widget.busy || count.isEmpty
            ? null
            : () => widget.onSubmit(count),
        child: Text(widget.submitLabel),
      ),
    );

    // The total and the button come first, so a cashier who does not know
    // the app sees how to go on without scrolling past every coin.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingMedium,
            vertical: AppDimensions.paddingSmall,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final total = Text(
                l10n.cashCountTotal(formatCents(countTotal(count))),
                key: const Key('count-total'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              );
              final clear = TextButton.icon(
                key: const Key('count-clear'),
                onPressed: count.isEmpty ? null : _clear,
                icon: const Icon(Icons.restart_alt),
                label: Text(l10n.cashCountClear),
              );
              if (box.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: total),
                        clear,
                      ],
                    ),
                    const SizedBox(height: AppDimensions.paddingSmall),
                    submit,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: total),
                  clear,
                  const SizedBox(width: AppDimensions.paddingSmall),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 200),
                    child: submit,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: AppDimensions.paddingMedium),
        group(l10n.cashCountBills, bills),
        const SizedBox(height: AppDimensions.paddingMedium),
        group(l10n.cashCountCoins, coins),
      ],
    );
  }
}

/// One bill or coin: its value, − / pieces / +, and what they add up to.
class _DenominationRow extends StatelessWidget {
  const _DenominationRow({
    required this.cents,
    required this.controller,
    required this.onStep,
    required this.onChanged,
  });

  final int cents;
  final TextEditingController controller;
  final ValueChanged<int> onStep;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pieces = int.tryParse(controller.text) ?? 0;
    final active = pieces > 0;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingSmall,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: active
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
            : theme.colorScheme.surface,
        border: Border.all(
          color: active
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              formatCents(cents),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton.filledTonal(
            key: Key('count-minus-$cents'),
            onPressed: active ? () => onStep(-1) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 72,
            child: TextField(
              key: Key('count-$cents'),
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: theme.textTheme.titleLarge,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: const InputDecoration(
                isDense: true,
                hintText: '0',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => onChanged(),
            ),
          ),
          IconButton.filledTonal(
            key: Key('count-plus-$cents'),
            onPressed: () => onStep(1),
            icon: const Icon(Icons.add),
          ),
          Expanded(
            child: Text(
              active ? formatCents(cents * pieces) : '',
              key: Key('count-subtotal-$cents'),
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
