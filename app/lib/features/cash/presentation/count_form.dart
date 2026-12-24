import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/cash_totals.dart';

/// What the cashier gave: bills and coins counted, or a total typed in one
/// go (M31), in which case [count] is empty.
typedef CountSubmit = void Function(Map<int, int> count, int totalCents);

/// Where the till remembers whether the drawer was last counted or typed.
const cashCountTypedKey = 'cashCountTyped';

/// Counting a drawer, with the total as it adds up. It knows nothing about
/// what the drawer should hold, so a blind close stays blind.
///
/// Two ways, chosen at the top and remembered on this tablet (M31): count
/// each bill and coin (− and +, or type how many), or type the total with a
/// large number pad when counting piece by piece is too slow.
class CountForm extends ConsumerStatefulWidget {
  const CountForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    this.busy = false,
    this.quickAmountsCents = const [],
  });

  final String submitLabel;
  final CountSubmit onSubmit;
  final bool busy;

  /// Amounts one tap away when typing the total (the usual floats).
  final List<int> quickAmountsCents;

  @override
  ConsumerState<CountForm> createState() => _CountFormState();
}

/// Bills are $20 and up; the rest are coins.
const _smallestBillCents = 2000;
const _maxPieces = 99999;

/// The most a typed total can be: $999,999.99.
const _maxTypedCents = 99999999;

class _CountFormState extends ConsumerState<CountForm> {
  final _fields = {
    for (final d in denominationsCents) d: TextEditingController(),
  };

  bool _typed = false;

  /// What was keyed in, as the cashier sees it: "1250" or "1250.5".
  String _keys = '';

  @override
  void initState() {
    super.initState();
    _loadMode();
  }

  Future<void> _loadMode() async {
    try {
      final db = ref.read(tillDatabaseProvider);
      final row = await (db.select(
        db.syncStateEntries,
      )..where((t) => t.key.equals(cashCountTypedKey))).getSingleOrNull();
      if (mounted && row?.intValue == 1) setState(() => _typed = true);
    } catch (_) {}
  }

  Future<void> _saveMode(bool typed) async {
    try {
      final db = ref.read(tillDatabaseProvider);
      await db
          .into(db.syncStateEntries)
          .insertOnConflictUpdate(
            SyncStateEntriesCompanion.insert(
              key: cashCountTypedKey,
              intValue: typed ? 1 : 0,
            ),
          );
    } catch (_) {}
  }

  void _setMode(bool typed) {
    if (typed == _typed) return;
    setState(() {
      // What was counted is carried over, so switching loses nothing.
      if (typed && _keys.isEmpty) {
        final counted = countTotal(_count);
        if (counted > 0) _keys = _keysOf(counted);
      }
      _typed = typed;
    });
    _saveMode(typed);
  }

  static String _keysOf(int cents) {
    final pesos = cents ~/ 100;
    final rest = cents % 100;
    if (rest == 0) return '$pesos';
    return rest % 10 == 0
        ? '$pesos.${rest ~/ 10}'
        : '$pesos.${rest.toString().padLeft(2, '0')}';
  }

  /// [_keys] in centavos.
  int get _typedCents {
    if (_keys.isEmpty) return 0;
    final parts = _keys.split('.');
    final pesos = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
    final dec = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    return pesos * 100 + (int.tryParse(dec) ?? 0);
  }

  void _key(String k) {
    var next = _keys;
    if (k == 'del') {
      if (next.isNotEmpty) next = next.substring(0, next.length - 1);
    } else if (k == '.') {
      if (next.contains('.')) return;
      next = next.isEmpty ? '0.' : '$next.';
    } else {
      final dot = next.indexOf('.');
      if (dot >= 0 && next.length - dot > 2) return;
      next = next == '0' ? k : '$next$k';
    }
    final old = _keys;
    _keys = next;
    if (_typedCents > _maxTypedCents) {
      _keys = old;
      return;
    }
    setState(() {});
  }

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
    final modes = SegmentedButton<bool>(
      key: const Key('count-mode'),
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, AppDimensions.preferredTouchTarget),
      ),
      segments: [
        ButtonSegment(
          value: false,
          icon: const Icon(Icons.payments_outlined),
          label: Text(
            l10n.cashCountByPieces,
            key: const Key('count-mode-pieces'),
          ),
        ),
        ButtonSegment(
          value: true,
          icon: const Icon(Icons.dialpad),
          label: Text(l10n.cashCountTyped, key: const Key('count-mode-typed')),
        ),
      ],
      selected: {_typed},
      onSelectionChanged: (v) => _setMode(v.first),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        modes,
        const SizedBox(height: AppDimensions.paddingMedium),
        if (_typed) _typedForm(context, l10n) else _piecesForm(context, l10n),
      ],
    );
  }

  /// The total typed in one go, with a large number pad.
  Widget _typedForm(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cents = _typedCents;
    Widget key(String k, {Widget? child}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 60,
          child: OutlinedButton(
            key: Key('count-key-$k'),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              foregroundColor: scheme.onSurface,
            ),
            onPressed: () => _key(k),
            child: child ?? Text(k),
          ),
        ),
      ),
    );
    final quick = {...widget.quickAmountsCents.where((c) => c > 0)};
    final submit = SizedBox(
      height: AppDimensions.largeTouchTarget,
      child: FilledButton(
        key: const Key('count-submit'),
        onPressed: widget.busy || cents <= 0
            ? null
            : () => widget.onSubmit(const {}, cents),
        child: Text(widget.submitLabel),
      ),
    );
    final amount = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.primary, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.cashTypedLabel,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            formatCents(cents),
            key: const Key('count-typed-total'),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The amount and the button first, as when counting, so the button
        // is in sight without scrolling past the keypad.
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 560
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    amount,
                    const SizedBox(height: AppDimensions.paddingSmall),
                    submit,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: amount),
                    const SizedBox(width: AppDimensions.paddingSmall),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 200),
                      child: submit,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppDimensions.paddingSmall),
        if (quick.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in quick)
                ActionChip(
                  key: Key('count-quick-$c'),
                  label: Text(formatCents(c)),
                  onPressed: () => setState(() => _keys = _keysOf(c)),
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.paddingSmall),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              for (final row in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
              ])
                Row(children: [for (final k in row) key(k)]),
              Row(
                children: [
                  key('.'),
                  key('0'),
                  key('del', child: const Icon(Icons.backspace_outlined)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _piecesForm(BuildContext context, AppLocalizations l10n) {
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
            : () => widget.onSubmit(count, countTotal(count)),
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
