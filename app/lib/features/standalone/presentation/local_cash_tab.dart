import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_database.dart';
import '../../../core/theme/backoffice_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../cash/data/cash_rules_store.dart';
import '../../cash/data/shift_repository.dart';
import '../../cash/domain/no_pin_item.dart';
import '../../cash/presentation/cash_settings_screen.dart';
import '../../cash/presentation/no_pin_review.dart';
import '../../sale/domain/ticket.dart' show saleClockProvider;

/// Light's Administrar › Caja (Caja sin PIN, 30 Dec 2026): what cashiers
/// did without a PIN, for the owner to review on the tablet, and the
/// rules for it. Same as the back office's Turnos › Movimientos sin PIN
/// and Administración › Caja.
class LocalCashTab extends ConsumerStatefulWidget {
  const LocalCashTab({super.key});

  @override
  ConsumerState<LocalCashTab> createState() => _LocalCashTabState();
}

class _LocalCashTabState extends ConsumerState<LocalCashTab> {
  bool _settings = false;
  bool _all = false;
  List<NoPinItem> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(tillDatabaseProvider);
    final rows = await ref
        .read(shiftRepositoryProvider)
        .noPinMovements(all: _all);
    final names = {for (final s in await db.getAllStaff()) s.id: s.displayName};
    final shifts = {
      for (final s in await db.select(db.localShifts).get()) s.id: s.openedAt,
    };
    if (!mounted) return;
    setState(() {
      _loading = false;
      _items = sortNoPin([
        for (final m in rows)
          NoPinItem(
            id: m.id,
            kind: m.kind,
            amountCents: m.amountCents,
            reason: m.reason,
            note: m.note,
            payee: m.payee,
            staffName: names[m.staffId] ?? '—',
            occurredAt: m.occurredAt,
            shiftOpenedAt: shifts[m.shiftId],
            state: noPinStateOf(
              kind: m.kind,
              urgent: m.urgent,
              reviewOutcome: m.reviewOutcome,
            ),
            urgent: m.urgent,
            urgentReason: m.urgentReason,
            slipFolio: m.slipFolio,
            reviewNote: m.reviewNote,
            reviewedAt: m.reviewedAt,
            reviewedByName: m.reviewedByName,
          ),
      ]);
    });
  }

  Future<String?> _review(NoPinItem item, String outcome, String? note) async {
    final session = ref.read(tillSessionProvider);
    await ref
        .read(shiftRepositoryProvider)
        .reviewNoPin(
          item.id,
          outcome: outcome,
          note: note,
          reviewerName: session?.staff.displayName ?? '—',
          now: ref.read(saleClockProvider)(),
        );
    await _load();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pending = _items.where((i) => i.state.open).length;
    final rules = ref.watch(cashRulesProvider).value;
    return ColoredBox(
      color: BoColors.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<bool>(
                  key: const Key('lc-section'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(
                        l10n.npToReviewCount(pending),
                        key: const Key('lc-review'),
                      ),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(
                        l10n.npSettings,
                        key: const Key('lc-settings'),
                      ),
                    ),
                  ],
                  selected: {_settings},
                  onSelectionChanged: (v) =>
                      setState(() => _settings = v.first),
                ),
                if (!_settings)
                  FilterChip(
                    key: const Key('lc-show-all'),
                    label: Text(l10n.npShowReviewed),
                    selected: _all,
                    showCheckmark: false,
                    onSelected: (v) {
                      setState(() => _all = v);
                      _load();
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: _settings
                ? rules == null
                      ? const Center(child: CircularProgressIndicator())
                      : CashRulesForm(
                          initial: rules,
                          light: true,
                          onSave: (r) async {
                            await writeCashRules(
                              ref.read(tillDatabaseProvider),
                              r,
                            );
                            ref.invalidate(cashRulesProvider);
                            return null;
                          },
                        )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                    child: NoPinReviewPanel(
                      items: _items,
                      loading: _loading,
                      showBranch: false,
                      onReview: _review,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
