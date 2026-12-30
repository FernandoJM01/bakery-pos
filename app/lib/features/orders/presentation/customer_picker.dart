import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/generated/models/customer.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../orders_admin/presentation/orders_admin_screen.dart';
import '../data/orders_repository.dart';
import 'order_actions.dart';

/// Two letters for a customer's round badge: "Doña Rosa" → "DR".
String customerInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.take(2).map((w) => w[0].toUpperCase()).join();
}

class CustomerBadge extends StatelessWidget {
  const CustomerBadge({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: AppColors.amberGlow,
      shape: BoxShape.circle,
    ),
    child: Text(
      customerInitials(name),
      style: TextStyle(
        color: AppColors.primaryAmberHover,
        fontWeight: FontWeight.w700,
        fontSize: size * .36,
      ),
    ),
  );
}

/// Saves the customer form on the till (M33): no server needed, it goes
/// with the next sync.
CustomerSaver tillCustomerSaver(WidgetRef ref, {String? id}) =>
    ({required name, phone, rfc, notes}) async {
      final staffId = ref.read(tillSessionProvider)?.staff.id;
      if (staffId == null) throw const CustomerSaveError();
      try {
        final saved = await ref
            .read(ordersRepositoryProvider)
            .saveCustomer(
              id: id,
              name: name,
              phone: phone,
              rfc: rfc,
              notes: notes,
              staffId: staffId,
            );
        refreshTickets(ref);
        syncSoon(ref);
        return saved;
      } on PhoneTakenException {
        throw const CustomerSaveError(phoneInUse: true);
      }
    };

/// Opens the customer form to fix a name or phone; the saved customer.
Future<Customer?> editCustomer(
  BuildContext context,
  WidgetRef ref,
  Customer c,
) => showDialog<Customer>(
  context: context,
  builder: (_) => CustomerFormDialog(
    customer: c,
    save: tillCustomerSaver(ref, id: c.id),
  ),
);

/// "¿Para quién es el pedido?" (M25): one search by name or phone that
/// ignores accents, each result with Editar, and "Cliente nuevo" right
/// below, so the same customer isn't created twice. Pops the customer.
class CustomerPickerDialog extends ConsumerStatefulWidget {
  const CustomerPickerDialog({super.key, this.title, this.allowNew = true});

  final String? title;
  final bool allowNew;

  @override
  ConsumerState<CustomerPickerDialog> createState() =>
      _CustomerPickerDialogState();
}

class _CustomerPickerDialogState extends ConsumerState<CustomerPickerDialog> {
  final _q = TextEditingController();
  Timer? _debounce;
  List<Customer> _found = const [];
  bool _failed = false;
  bool _searched = false;
  int _generation = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 250), _search);
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    final generation = ++_generation;
    if (q.length < 2) {
      setState(() {
        _found = const [];
        _searched = false;
      });
      return;
    }
    try {
      final found = await ref.read(ordersRepositoryProvider).searchCustomers(q);
      if (!mounted || generation != _generation) return;
      setState(() {
        _found = found;
        _failed = false;
        _searched = true;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _failed = true);
      }
    }
  }

  Future<void> _create() async {
    final c = await showDialog<Customer>(
      context: context,
      builder: (_) => CustomerFormDialog(
        initialName: _q.text.trim(),
        save: tillCustomerSaver(ref),
      ),
    );
    if (c != null && mounted) Navigator.of(context).pop(c);
  }

  Future<void> _edit(Customer c) async {
    final saved = await editCustomer(context, ref, c);
    if (saved == null || !mounted) return;
    setState(() {
      _found = [
        for (final x in _found)
          if (x.id == saved.id) saved else x,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final q = _q.text.trim();
    return Dialog(
      key: const Key('customer-picker'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title ?? l10n.pdWho,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonClose,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('customer-search'),
                controller: _q,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (_) => _search(),
                style: const TextStyle(fontSize: 17),
                decoration: InputDecoration(
                  hintText: l10n.ordersSearchCustomer,
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    l10n.ordersNeedsServer,
                    style: const TextStyle(color: AppColors.alertRed),
                  ),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (q.length < 2)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          l10n.pdTypeToSearch,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    if (_searched && _found.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          l10n.ordersNoCustomers,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    for (final c in _found)
                      ListTile(
                        key: Key('customer-${c.id}'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: CustomerBadge(name: c.name, size: 38),
                        title: Text(
                          c.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (c.phone != null) c.phone!,
                            l10n.ordersBalance(formatCents(c.balanceCents)),
                          ].join(' · '),
                        ),
                        trailing: TextButton.icon(
                          key: Key('customer-edit-${c.id}'),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(l10n.pdEditCustomer),
                          onPressed: () => _edit(c),
                        ),
                        onTap: () => Navigator.of(context).pop(c),
                      ),
                  ],
                ),
              ),
              if (widget.allowNew && q.length >= 2) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('customer-create'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    alignment: Alignment.centerLeft,
                  ),
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(l10n.pdNewCustomerNamed(q)),
                  onPressed: _create,
                ),
              ],
              const SizedBox(height: 10),
              Text(
                l10n.pdWhoHint,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
