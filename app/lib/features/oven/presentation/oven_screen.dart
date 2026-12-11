import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/storage/local_database.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../printing/data/printer_service.dart';
import '../../printing/domain/documents.dart';
import '../../printing/domain/escpos.dart';
import '../../sale/data/sale_repository.dart';
import '../../sale/domain/ticket.dart';
import '../../sale/presentation/payment_dialog.dart';
import '../data/oven_repository.dart';
import '../domain/oven_fee.dart';

final ovenRulesProvider = FutureProvider<List<LocalOvenRule>>(
  (ref) => ref.watch(ovenRepositoryProvider).rules(),
);

final ovenEnabledProvider = FutureProvider<bool>(
  (ref) => ref.watch(ovenRepositoryProvider).enabled(),
);

String _hm(DateTime d) {
  final t = d.toLocal();
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

String _kg(int grams) =>
    (grams / 1000).toStringAsFixed(grams % 100 == 0 ? 1 : 2);

/// The slip with the tag number the customer keeps (M8.1).
List<PrintLine> ovenClaimDocument(
  AppLocalizations l10n,
  OvenDish d,
  String ruleName,
  String? branch,
) => [
  if (branch != null) PrintLine(branch, bold: true, center: true),
  PrintLine(l10n.ovenClaimTitle, bold: true, center: true),
  PrintLine(l10n.ovenTag(d.tag), bold: true, center: true, large: true),
  const PrintLine.rule(),
  PrintLine(d.customerName, bold: true),
  if (d.phone != null) PrintLine(d.phone!),
  PrintLine(d.description),
  if (d.notes != null) PrintLine(l10n.ovenNotesLine(d.notes!)),
  PrintLine(l10n.ovenDishWeight(ruleName, _kg(d.weightGrams))),
  PrintLine(l10n.ovenRequested(formatPrintDate(d.requestedAt))),
  if (d.readyAt != null) PrintLine(l10n.ovenReadyAt(_hm(d.readyAt!))),
  const PrintLine.rule(),
  PrintLine(
    d.paid ? l10n.ovenFeePaid : l10n.ovenFeeDue,
    right: formatCents(d.feeCents),
    bold: true,
  ),
];

/// Horno on the till (M8): drop-off and pickup at the counter, and the board
/// for the bakers. Each part shows only with its permission.
class OvenScreen extends ConsumerWidget {
  const OvenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(tillSessionProvider);
    final enabled = ref.watch(ovenEnabledProvider).value ?? false;
    if (!enabled) {
      return Center(child: Text(l10n.ovenOff, key: const Key('oven-off')));
    }
    final counter = session?.hasPermission('oven.intake_pickup') == true;
    final board = session?.hasPermission('oven.board') == true;
    if (counter && board) {
      return DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(
              tabs: [
                Tab(key: const Key('tab-counter'), text: l10n.ovenCounter),
                Tab(key: const Key('tab-board'), text: l10n.ovenBoard),
              ],
            ),
            const Expanded(child: TabBarView(children: [_Counter(), _Board()])),
          ],
        ),
      );
    }
    return board && !counter ? const _Board() : const _Counter();
  }
}

class _Counter extends ConsumerWidget {
  const _Counter();

  Future<void> _print(
    WidgetRef ref,
    AppLocalizations l10n,
    OvenDish d,
    List<LocalOvenRule> rules,
  ) async {
    final name = rules.where((r) => r.id == d.ruleId).firstOrNull?.name ?? '';
    await ref
        .read(printerServiceProvider)
        .print(
          ovenClaimDocument(
            l10n,
            d,
            name,
            ref.read(enrolledBranchNameProvider).value,
          ),
        );
  }

  /// Takes the fee as a sale; null when the cashier closes the dialog.
  static Future<String?> payFee(
    BuildContext context,
    WidgetRef ref,
    LocalOvenRule rule,
    int feeCents,
  ) async {
    final session = ref.read(tillSessionProvider);
    if (session == null) return null;
    final receipt = await showDialog<SaleReceipt>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaymentDialog(
        totalCents: feeCents,
        onFinish: (tendered) => ref
            .read(ovenRepositoryProvider)
            .payFee(
              rule: rule,
              feeCents: feeCents,
              cashier: session.staff,
              tenderedCents: tendered,
              now: ref.read(saleClockProvider)(),
            ),
      ),
    );
    if (receipt == null) return null;
    await ref.read(printerServiceProvider).kickDrawer();
    return receipt.saleId;
  }

  Future<void> _pickUp(
    BuildContext context,
    WidgetRef ref,
    OvenDish d,
    List<LocalOvenRule> rules,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(tillSessionProvider);
    if (session == null) return;
    String? saleId;
    if (!d.paid) {
      final rule = rules.where((r) => r.id == d.ruleId).firstOrNull;
      if (rule == null) return;
      try {
        saleId = await payFee(context, ref, rule, d.feeCents);
      } on NoOpenShiftException {
        messenger.showSnackBar(SnackBar(content: Text(l10n.saleNoShift)));
        return;
      }
      if (saleId == null) return;
    }
    await ref
        .read(ovenRepositoryProvider)
        .pickUp(
          d.id,
          session.staff.id,
          ref.read(saleClockProvider)(),
          feeSaleId: saleId,
        );
    ref.invalidate(ovenDishesProvider);
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.ovenPickedUp(d.tag, d.customerName))),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dishes = ref.watch(ovenDishesProvider).value ?? const <OvenDish>[];
    final rules = ref.watch(ovenRulesProvider).value ?? const <LocalOvenRule>[];
    final ready = [
      for (final d in dishes)
        if (d.status == 'READY') d,
    ];
    final waiting = [
      for (final d in dishes)
        if (d.status == 'RECEIVED' || d.status == 'IN_OVEN') d,
    ];
    return ListView(
      key: const Key('oven-counter'),
      padding: const EdgeInsets.all(AppDimensions.paddingLarge),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('oven-new'),
            icon: const Icon(Icons.add),
            label: Text(l10n.ovenNewDish),
            onPressed: rules.isEmpty
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final d = await showDialog<OvenDish>(
                      context: context,
                      builder: (_) => _IntakeDialog(rules: rules),
                    );
                    if (d == null) return;
                    ref.invalidate(ovenDishesProvider);
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          l10n.ovenReceivedTag(d.tag, d.customerName),
                        ),
                      ),
                    );
                    await _print(ref, l10n, d, rules);
                  },
          ),
        ),
        const SizedBox(height: AppDimensions.paddingMedium),
        Text(l10n.ovenReadyToCall, style: theme.textTheme.titleMedium),
        if (ready.isEmpty) Text(l10n.ovenNoneReady),
        for (final d in ready)
          Card(
            key: Key('ready-${d.id}'),
            child: ListTile(
              leading: CircleAvatar(child: Text(d.tag)),
              title: Text(d.customerName),
              subtitle: Text(
                l10n.ovenReadyLine(
                  d.description,
                  _hm(d.readyAt ?? d.requestedAt),
                  d.phone ?? '',
                ),
              ),
              isThreeLine: true,
              trailing: FilledButton(
                key: Key('pickup-${d.id}'),
                onPressed: () => _pickUp(context, ref, d, rules),
                child: Text(
                  d.paid
                      ? l10n.ovenHandOver
                      : l10n.ovenChargeAndHandOver(formatCents(d.feeCents)),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppDimensions.paddingMedium),
        Text(l10n.ovenWaiting, style: theme.textTheme.titleMedium),
        for (final d in waiting)
          ListTile(
            key: Key('waiting-${d.id}'),
            leading: CircleAvatar(child: Text(d.tag)),
            title: Text(d.customerName),
            subtitle: Text(l10n.ovenRequested(formatPrintDate(d.requestedAt))),
            trailing: Text(
              d.status == 'IN_OVEN' ? l10n.ovenInOven : l10n.ovenReceived,
            ),
            onTap: () => _print(ref, l10n, d, rules),
          ),
      ],
    );
  }
}

/// The containers offered as chips; anything else goes in the notes.
const ovenContainers = [
  'ovenContainerFoil',
  'ovenContainerGlass',
  'ovenContainerClay',
  'ovenContainerPot',
  'ovenContainerBag',
];

String _containerLabel(AppLocalizations l10n, String key) => switch (key) {
  'ovenContainerFoil' => l10n.ovenContainerFoil,
  'ovenContainerGlass' => l10n.ovenContainerGlass,
  'ovenContainerClay' => l10n.ovenContainerClay,
  'ovenContainerPot' => l10n.ovenContainerPot,
  _ => l10n.ovenContainerBag,
};

/// The rule an "Otro" dish is charged by: one named like "otro" or
/// "general" when the branch set one up, else the first.
LocalOvenRule ovenOtherRule(List<LocalOvenRule> rules) =>
    rules.where((r) {
      final n = r.name.toLowerCase();
      return n.contains('otro') || n.contains('general');
    }).firstOrNull ??
    rules.first;

/// Recibir platillo (M18 design): the system hands out the ficha, the dish
/// is a button per fee rule or "Otro" with its name typed, the container
/// and lid are chips, and observations go on the slip.
class _IntakeDialog extends ConsumerStatefulWidget {
  const _IntakeDialog({required this.rules});

  final List<LocalOvenRule> rules;

  @override
  ConsumerState<_IntakeDialog> createState() => _IntakeDialogState();
}

class _IntakeDialogState extends ConsumerState<_IntakeDialog> {
  final _tag = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _other = TextEditingController();
  final _notes = TextEditingController();
  final _kg = TextEditingController();
  late List<OvenDish> _dishes;
  bool _editTag = false;

  /// A fee rule, or null for "Otro".
  LocalOvenRule? _rule;
  late LocalOvenRule _otherRule = ovenOtherRule(widget.rules);
  String? _container;
  bool _lid = false;
  late List<TimeOfDay> _times;
  late TimeOfDay _time;
  bool _payNow = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dishes = ref.read(ovenDishesProvider).value ?? const [];
    _tag.text = nextFreeOvenTag(_dishes);
    _rule = widget.rules.length == 1 ? widget.rules.first : null;
    final now = ref.read(saleClockProvider)();
    // Two, three and four hours ahead, on the hour.
    final base = now.minute == 0 ? now.hour : now.hour + 1;
    _times = [
      for (final h in [base + 2, base + 3, base + 4])
        if (h < 24) TimeOfDay(hour: h, minute: 0),
    ];
    if (_times.isEmpty) _times = [const TimeOfDay(hour: 23, minute: 0)];
    _time = _times[_times.length > 1 ? 1 : 0];
  }

  @override
  void dispose() {
    for (final c in [_tag, _name, _phone, _other, _notes, _kg]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _grams {
    final v = double.tryParse(_kg.text.replaceAll(',', '.'));
    if (v == null || v <= 0) return null;
    final g = (v * 1000).round();
    return g < 1 || g > ovenMaxGrams ? null : g;
  }

  /// The rule the fee comes from: the chosen dish, or the "Otro" one.
  LocalOvenRule get _feeRule => _rule ?? _otherRule;

  bool get _isOther => _rule == null && _chosen;
  bool _chosen = false;

  /// "Pavo · Charola de aluminio · trae tapa", at most 200 characters.
  String _description(AppLocalizations l10n) {
    final parts = [
      _rule?.name ?? _other.text.trim(),
      if (_container != null) _containerLabel(l10n, _container!),
      if (_lid) l10n.ovenLidShort,
    ];
    final d = parts.where((p) => p.isNotEmpty).join(' · ');
    return d.length > 200 ? d.substring(0, 200) : d;
  }

  void _addNote(String chip) {
    final t = _notes.text.trim();
    if (t.contains(chip)) return;
    _notes.text = t.isEmpty ? chip : '$t, ${chip.toLowerCase()}';
    setState(() {});
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final grams = _grams;
    final session = ref.read(tillSessionProvider);
    final tag = _tag.text.trim();
    if (session == null ||
        grams == null ||
        tag.isEmpty ||
        _name.text.trim().isEmpty ||
        !_chosen ||
        (_isOther && _other.text.trim().isEmpty)) {
      setState(() => _error = l10n.ovenIncomplete);
      return;
    }
    if (ovenTagInUse(_dishes, tag)) {
      setState(() => _error = l10n.ovenTagTaken(tag));
      return;
    }
    if (cleanOvenPhone(_phone.text) == '') {
      setState(() => _error = l10n.ovenBadPhone);
      return;
    }
    final rule = _feeRule;
    final now = ref.read(saleClockProvider)();
    final fee = ovenFee(rule.baseCents, rule.perKgCents, grams);
    String? saleId;
    if (_payNow) {
      try {
        saleId = await _Counter.payFee(context, ref, rule, fee);
      } on NoOpenShiftException {
        setState(() => _error = l10n.saleNoShift);
        return;
      }
      if (saleId == null) return;
    }
    if (!mounted) return;
    final today = DateTime(
      now.year,
      now.month,
      now.day,
      _time.hour,
      _time.minute,
    );
    final requested = today.isBefore(now)
        ? today.add(const Duration(days: 1))
        : today;
    final description = _description(l10n);
    final notes = _notes.text.trim();
    final id = await ref
        .read(ovenRepositoryProvider)
        .receive(
          tag: tag,
          customerName: _name.text,
          phone: _phone.text,
          description: description,
          notes: notes,
          rule: rule,
          weightGrams: grams,
          requestedAt: requested,
          staffId: session.staff.id,
          feeSaleId: saleId,
          now: now,
        );
    if (!mounted) return;
    Navigator.of(context).pop(
      OvenDish(
        id: id,
        tag: tag,
        customerName: _name.text.trim(),
        phone: cleanOvenPhone(_phone.text),
        description: description,
        notes: notes.isEmpty ? null : notes,
        ruleId: rule.id,
        weightGrams: grams,
        feeCents: fee,
        requestedAt: requested,
        status: 'RECEIVED',
        readyAt: null,
        paid: saleId != null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final branch = ref.watch(enrolledBranchNameProvider).value;
    final grams = _grams;
    final rule = _feeRule;
    final fee = grams == null || !_chosen
        ? null
        : ovenFee(rule.baseCents, rule.perKgCents, grams);
    const label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Color(0xFF4A4540),
    );
    InputDecoration box(String? hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      counterText: '',
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
    Widget field(String title, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: label),
        const SizedBox(height: 6),
        child,
      ],
    );
    Widget choice({
      required Key key,
      required bool selected,
      required VoidCallback onTap,
      required String title,
      String? subtitle,
      double height = 64,
    }) => SizedBox(
      height: height,
      child: OutlinedButton(
        key: key,
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          backgroundColor: selected ? scheme.primaryContainer : Colors.white,
          side: BorderSide(
            color: selected ? scheme.primary : const Color(0xFFE6E2DC),
            width: selected ? 2 : 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: selected
                    ? scheme.onPrimaryContainer
                    : const Color(0xFF1D1B19),
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B655E)),
              ),
          ],
        ),
      ),
    );
    String rate(LocalOvenRule r) =>
        l10n.ovenRuleRate(formatCents(r.baseCents), formatCents(r.perKgCents));

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('oven-tag-card'),
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1D1B19),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ovenTagLabel,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    if (_editTag)
                      SizedBox(
                        width: 140,
                        child: TextField(
                          key: const Key('oven-tag'),
                          controller: _tag,
                          autofocus: true,
                          maxLength: 10,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: const InputDecoration(
                            counterText: '',
                            isDense: true,
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Colors.white54),
                            ),
                          ),
                          onChanged: (_) => setState(() => _error = null),
                        ),
                      )
                    else
                      Text(
                        _tag.text,
                        key: const Key('oven-tag-auto'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 52,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      _editTag && ovenTagInUse(_dishes, _tag.text)
                          ? l10n.ovenTagTaken(_tag.text.trim())
                          : branch == null
                          ? l10n.ovenTagNextFree
                          : l10n.ovenTagNextFreeIn(branch),
                      style: TextStyle(
                        color: _editTag && ovenTagInUse(_dishes, _tag.text)
                            ? const Color(0xFFFFB4A8)
                            : Colors.white70,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (!_editTag)
                OutlinedButton(
                  key: const Key('oven-tag-change'),
                  onPressed: () => setState(() => _editTag = true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  child: Text(l10n.ovenTagChange),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        field(
          l10n.ovenCustomerLabel,
          TextField(
            key: const Key('oven-name'),
            controller: _name,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            decoration: box(null),
          ),
        ),
        const SizedBox(height: 14),
        field(
          l10n.ovenPhoneLabel,
          TextField(
            key: const Key('oven-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: box(null),
          ),
        ),
        const SizedBox(height: 14),
        Text(l10n.ovenPickupAt, style: label),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final (i, t) in _times.indexed) ...[
              Expanded(
                child: choice(
                  key: Key('oven-time-$i'),
                  selected: _time == t,
                  onTap: () => setState(() => _time = t),
                  title: t.format(context),
                  height: 48,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: choice(
                key: const Key('oven-time'),
                selected: !_times.contains(_time),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _time,
                  );
                  if (t != null) setState(() => _time = t);
                },
                title: _times.contains(_time)
                    ? l10n.ovenTimeOther
                    : _time.format(context),
                height: 48,
              ),
            ),
          ],
        ),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.ovenWhatDish, style: label),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.3,
          children: [
            for (final r in widget.rules)
              choice(
                key: Key('oven-rule-${r.id}'),
                selected: _chosen && _rule?.id == r.id,
                onTap: () => setState(() {
                  _rule = r;
                  _chosen = true;
                }),
                title: r.name,
                subtitle: rate(r),
              ),
            choice(
              key: const Key('oven-other'),
              selected: _isOther,
              onTap: () => setState(() {
                _rule = null;
                _chosen = true;
              }),
              title: l10n.ovenOther,
              subtitle: rate(_otherRule),
            ),
          ],
        ),
        if (_isOther) ...[
          const SizedBox(height: 8),
          TextField(
            key: const Key('oven-other-text'),
            controller: _other,
            autofocus: true,
            maxLength: 80,
            decoration: box(l10n.ovenOtherHint),
            onChanged: (_) => setState(() {}),
          ),
          if (widget.rules.length > 1) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.ovenChargeAs, style: label),
                for (final r in widget.rules)
                  ChoiceChip(
                    key: Key('oven-other-rule-${r.id}'),
                    label: Text(r.name),
                    selected: _otherRule.id == r.id,
                    onSelected: (_) => setState(() => _otherRule = r),
                  ),
              ],
            ),
          ],
        ],
        const SizedBox(height: 14),
        Text(l10n.ovenContainerLabel, style: label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in ovenContainers)
              ChoiceChip(
                key: Key('oven-container-$c'),
                label: Text(_containerLabel(l10n, c)),
                selected: _container == c,
                onSelected: (on) => setState(() => _container = on ? c : null),
              ),
            FilterChip(
              key: const Key('oven-lid'),
              label: Text(l10n.ovenLid),
              selected: _lid,
              onSelected: (v) => setState(() => _lid = v),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: field(
                l10n.ovenWeightKg,
                TextField(
                  key: const Key('oven-kg'),
                  controller: _kg,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: box(null),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: field(
                l10n.ovenNotesLabel,
                TextField(
                  key: const Key('oven-notes'),
                  controller: _notes,
                  maxLength: 300,
                  minLines: 2,
                  maxLines: 3,
                  decoration: box(l10n.ovenNotesHint),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final chip in [
              l10n.ovenNoteSeasoned,
              l10n.ovenNoteWellDone,
              l10n.ovenNoteCover,
              l10n.ovenNoteFragile,
            ])
              ActionChip(label: Text(chip), onPressed: () => _addNote(chip)),
          ],
        ),
      ],
    );

    return Dialog(
      key: const Key('oven-intake'),
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: const Color(0xFFF7F6F4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040, maxHeight: 860),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.ovenNewDish,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonCancel,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: LayoutBuilder(
                  builder: (context, c) => c.maxWidth < 760
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [left, const SizedBox(height: 20), right],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 330, child: left),
                            const SizedBox(width: 24),
                            Expanded(child: right),
                          ],
                        ),
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  _error!,
                  key: const Key('oven-error'),
                  style: const TextStyle(color: AppColors.alertRed),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: fee == null
                        ? Text(
                            l10n.ovenFeePending,
                            style: const TextStyle(color: Color(0xFF6B655E)),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatCents(fee),
                                key: const Key('oven-fee-total'),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                l10n.ovenFeeLine(
                                  formatCents(rule.baseCents),
                                  formatCents(rule.perKgCents),
                                  formatCents(fee),
                                ),
                                key: const Key('oven-fee'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF6B655E),
                                ),
                              ),
                            ],
                          ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        key: const Key('oven-pay-now'),
                        value: _payNow,
                        onChanged: (v) => setState(() => _payNow = v),
                      ),
                      const SizedBox(width: 6),
                      Text(l10n.ovenPayNow),
                    ],
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    height: 56,
                    child: FilledButton.icon(
                      key: const Key('oven-save'),
                      icon: const Icon(Icons.print_outlined),
                      onPressed: _save,
                      label: Text(l10n.ovenReceiveAndPrint(_tag.text.trim())),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bakers' queue by requested time (M8.2).
class _Board extends ConsumerWidget {
  const _Board();

  Future<void> _step(WidgetRef ref, OvenDish d, String status) async {
    final staff = ref.read(tillSessionProvider)?.staff;
    if (staff == null) return;
    await ref
        .read(ovenRepositoryProvider)
        .mark(d.id, status, staff.id, ref.read(saleClockProvider)());
    ref.invalidate(ovenDishesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final dishes = ref.watch(ovenDishesProvider).value ?? const <OvenDish>[];
    final queue = [
      for (final d in dishes)
        if (d.status == 'RECEIVED' || d.status == 'IN_OVEN') d,
    ];
    if (queue.isEmpty) {
      return Center(child: Text(l10n.ovenQueueEmpty));
    }
    return ListView(
      key: const Key('oven-board'),
      padding: const EdgeInsets.all(AppDimensions.paddingLarge),
      children: [
        for (final d in queue)
          Card(
            key: Key('board-${d.id}'),
            color: d.status == 'IN_OVEN' ? AppColors.amberGlow : null,
            child: ListTile(
              leading: CircleAvatar(child: Text(d.tag)),
              title: Text(d.description),
              subtitle: Text(
                d.notes == null
                    ? l10n.ovenBoardLine(
                        d.customerName,
                        _kg(d.weightGrams),
                        _hm(d.requestedAt),
                      )
                    : l10n.ovenBoardLineNotes(
                        l10n.ovenBoardLine(
                          d.customerName,
                          _kg(d.weightGrams),
                          _hm(d.requestedAt),
                        ),
                        d.notes!,
                      ),
              ),
              isThreeLine: d.notes != null,
              trailing: d.status == 'RECEIVED'
                  ? FilledButton(
                      key: Key('in-oven-${d.id}'),
                      onPressed: () => _step(ref, d, 'IN_OVEN'),
                      child: Text(l10n.ovenToOven),
                    )
                  : FilledButton(
                      key: Key('ready-btn-${d.id}'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.successGreen,
                      ),
                      onPressed: () => _step(ref, d, 'READY'),
                      child: Text(l10n.ovenMarkReady),
                    ),
            ),
          ),
      ],
    );
  }
}
