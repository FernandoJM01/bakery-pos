import 'package:bakery_pos/core/api/generated/models/role.dart';
import 'package:bakery_pos/core/onboarding/tutorials_api.dart';
import 'package:bakery_pos/core/api/generated/models/staff.dart';
import 'package:bakery_pos/core/api/generated/models/staff_update.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/backoffice/common/admin_views.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/staff/data/staff_admin_service.dart';
import 'package:bakery_pos/features/staff/presentation/staff_form_dialog.dart';
import 'package:bakery_pos/features/staff/presentation/staff_labels.dart';
import 'package:bakery_pos/features/staff/presentation/staff_news.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  String? _branchId;
  Role? _role;
  bool _showInactive = false;

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _setActive(Staff staff, bool active) async {
    final l10n = AppLocalizations.of(context)!;
    if (!active) {
      final ok = await confirmAdminAction(
        context,
        title: l10n.staffDeactivateTitle(staff.displayName),
        message: l10n.staffDeactivateMessage,
        confirmLabel: l10n.staffDeactivate,
      );
      if (!ok) return;
    }
    try {
      await ref
          .read(staffAdminProvider.notifier)
          .updateStaff(staff.id, StaffUpdate(isActive: active));
      _snack(active ? l10n.staffReactivated : l10n.staffDeactivated);
    } catch (e) {
      _snack(staffErrorText(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final staffState = ref.watch(staffAdminProvider);
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final branchNames = {for (final b in branches) b.id: b.name};
    // «Novedades»: who has seen this release's news (empty if unknown).
    final newsSeen = ref.watch(staffNewsSeenProvider).value;

    return Scaffold(
      appBar: adminSectionBar(
        context,

        title: Text(l10n.staffTitle),
        actions: [
          IconButton(
            key: const Key('refresh-staff-button'),
            icon: const Icon(Icons.refresh),
            tooltip: l10n.commonRefresh,
            onPressed: () => ref.read(staffAdminProvider.notifier).refresh(),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppDimensions.paddingMedium),
            child: ElevatedButton.icon(
              key: const Key('create-staff-button'),
              icon: const Icon(Icons.person_add_alt),
              label: Text(l10n.staffNew),
              onPressed: () async {
                final created = await showDialog<bool>(
                  context: context,
                  builder: (_) => const StaffFormDialog(),
                );
                if (created == true) _snack(l10n.staffCreated);
              },
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: isAdminPhone(context)
                ? const EdgeInsets.fromLTRB(16, 12, 16, 12)
                : const EdgeInsets.all(AppDimensions.paddingMedium),
            child: AdminFilterBar(
              key: const Key('staff-filter-bar'),
              activeCount:
                  (_branchId == null ? 0 : 1) +
                  (_role == null ? 0 : 1) +
                  (_showInactive ? 1 : 0),
              onClear: () => setState(() {
                _branchId = null;
                _role = null;
                _showInactive = false;
              }),
              builder: (_) => Wrap(
                spacing: AppDimensions.paddingMedium,
                runSpacing: AppDimensions.paddingMedium,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    child: DropdownButtonFormField<String?>(
                      key: const Key('staff-branch-filter'),
                      initialValue: _branchId,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.staffBranch),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l10n.allBranches),
                        ),
                        for (final b in branches)
                          DropdownMenuItem(value: b.id, child: Text(b.name)),
                      ],
                      onChanged: (v) => setState(() => _branchId = v),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<Role?>(
                      key: const Key('staff-role-filter'),
                      initialValue: _role,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.staffRole),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l10n.allRoles),
                        ),
                        for (final r in Role.$valuesDefined)
                          DropdownMenuItem(
                            value: r,
                            child: Text(roleLabel(r, l10n)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _role = v),
                    ),
                  ),
                  FilterChip(
                    key: const Key('staff-show-inactive'),
                    label: Text(l10n.staffShowInactive),
                    selected: _showInactive,
                    onSelected: (v) => setState(() => _showInactive = v),
                  ),
                  const AdminViewToggle(section: 'staff'),
                ],
              ),
            ),
          ),
          if (newsSeen != null && staffState.value != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                isAdminPhone(context) ? 16 : AppDimensions.paddingMedium,
                0,
                isAdminPhone(context) ? 16 : AppDimensions.paddingMedium,
                12,
              ),
              child: Builder(
                builder: (_) {
                  final people = staffState.value!
                      .where((s) => s.isActive && newsAppliesTo(s.role.json))
                      .toList();
                  return StaffNewsSummary(
                    seen: people
                        .where((s) => newsSeen.containsKey(s.id))
                        .length,
                    total: people.length,
                  );
                },
              ),
            ),
          Expanded(
            child: staffState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.staffErrorLoading,
                      style: const TextStyle(color: BoColors.danger),
                    ),
                    const SizedBox(height: AppDimensions.paddingMedium),
                    ElevatedButton(
                      onPressed: () =>
                          ref.read(staffAdminProvider.notifier).refresh(),
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              ),
              data: (all) {
                final rows =
                    all
                        .where((s) => _showInactive || s.isActive)
                        .where((s) => _role == null || s.role == _role)
                        .where(
                          (s) =>
                              _branchId == null ||
                              s.branchIds.contains(_branchId),
                        )
                        .toList()
                      ..sort((a, b) => a.fullName.compareTo(b.fullName));
                if (rows.isEmpty) {
                  return Center(child: Text(l10n.staffEmpty));
                }
                if (isAdminPhone(context)) {
                  return ListView(
                    key: const Key('staff-list'),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      AdminTableFrame(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, st) in rows.indexed)
                              AdminListRow(
                                key: Key('staff-row-${st.id}'),
                                showDivider: i > 0,
                                leading: _Avatar(
                                  name: st.fullName,
                                  size: 40,
                                  faded: !st.isActive,
                                ),
                                title: st.fullName,
                                subtitle: [
                                  roleLabel(st.role, l10n),
                                  st.branchIds
                                      .map((id) => branchNames[id] ?? '—')
                                      .join(', '),
                                ].join(' · '),
                                trailingBelow: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _status(st, l10n),
                                    if (newsSeen != null) ...[
                                      const SizedBox(height: 4),
                                      StaffNewsChip(
                                        role: st.role.json,
                                        seen: newsSeen.containsKey(st.id),
                                        seenAt: newsSeen[st.id],
                                      ),
                                    ],
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: _actions(st, l10n),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                if (ref.watch(adminViewProvider('staff')) == AdminView.cards) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.paddingMedium,
                      0,
                      AppDimensions.paddingMedium,
                      AppDimensions.paddingMedium,
                    ),
                    child: AdminCardGrid(
                      itemCount: rows.length,
                      minCardWidth: 240,
                      cardHeight: 280,
                      itemBuilder: (context, i) =>
                          _card(rows[i], branchNames, l10n),
                    ),
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.paddingMedium,
                  ),
                  child: AdminTableFrame(
                    child: AdminTableScroll(
                      child: DataTable(
                        key: const Key('staff-table'),
                        columns: [
                          DataColumn(label: Text(l10n.staffFullName)),
                          DataColumn(label: Text(l10n.staffDisplayName)),
                          DataColumn(label: Text(l10n.staffRole)),
                          DataColumn(label: Text(l10n.staffBranches)),
                          DataColumn(label: Text(l10n.branchesStatus)),
                          if (newsSeen != null)
                            DataColumn(
                              label: Text(
                                l10n.staffNewsColumn(Tutorials.tillNewsVersion),
                              ),
                            ),
                          const DataColumn(label: SizedBox.shrink()),
                        ],
                        rows: [
                          for (final s in rows)
                            _row(s, branchNames, l10n, newsSeen),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  DataRow _row(
    Staff s,
    Map<String, String> branchNames,
    AppLocalizations l10n,
    Map<String, String>? newsSeen,
  ) {
    return DataRow(
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Avatar(name: s.fullName, size: 36, faded: !s.isActive),
              const SizedBox(width: 12),
              Text(
                s.fullName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        DataCell(Text(s.displayName)),
        DataCell(Text(roleLabel(s.role, l10n))),
        DataCell(
          Text(s.branchIds.map((id) => branchNames[id] ?? '—').join(', ')),
        ),
        DataCell(_status(s, l10n)),
        if (newsSeen != null)
          DataCell(
            StaffNewsChip(
              key: Key('staff-news-${s.id}'),
              role: s.role.json,
              seen: newsSeen.containsKey(s.id),
              seenAt: newsSeen[s.id],
            ),
          ),
        DataCell(
          Row(mainAxisSize: MainAxisSize.min, children: _actions(s, l10n)),
        ),
      ],
    );
  }

  Widget _status(Staff s, AppLocalizations l10n) {
    final locked =
        s.lockedUntil != null && s.lockedUntil!.isAfter(DateTime.now());
    return AdminStatusChip(
      label: !s.isActive
          ? l10n.staffInactive
          : locked
          ? l10n.staffLocked
          : l10n.staffActive,
      tone: !s.isActive
          ? BoTone.neutral
          : locked
          ? BoTone.danger
          : BoTone.success,
    );
  }

  /// A person as a card: avatar, name, name on the till, role, branches,
  /// status, and the same actions as the table.
  Widget _card(
    Staff s,
    Map<String, String> branchNames,
    AppLocalizations l10n,
  ) {
    final branches = s.branchIds.map((id) => branchNames[id] ?? '—').join(', ');
    return AdminCard(
      key: Key('staff-card-${s.id}'),
      child: Column(
        children: [
          _Avatar(name: s.fullName, size: 60, faded: !s.isActive),
          const SizedBox(height: 10),
          Text(
            s.fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: BoColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.staffOnTill(s.displayName),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: BoColors.muted),
          ),
          const SizedBox(height: 8),
          AdminStatusChip(label: roleLabel(s.role, l10n), tone: BoTone.info),
          const Spacer(),
          const Divider(height: 16),
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 15, color: BoColors.muted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  branches,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
                ),
              ),
              _status(s, l10n),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: _actions(s, l10n),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(Staff s, AppLocalizations l10n) {
    return [
      IconButton(
        key: Key('edit-staff-${s.id}'),
        icon: const Icon(Icons.edit_outlined),
        tooltip: l10n.staffEdit,
        onPressed: () async {
          final saved = await showDialog<bool>(
            context: context,
            builder: (_) => StaffFormDialog(staff: s),
          );
          if (saved == true) _snack(l10n.staffUpdated);
        },
      ),
      IconButton(
        key: Key('pin-staff-${s.id}'),
        icon: const Icon(Icons.pin_outlined),
        tooltip: l10n.staffResetPin,
        onPressed: !s.isActive
            ? null
            : () async {
                final saved = await showDialog<bool>(
                  context: context,
                  builder: (_) => StaffPinDialog(staff: s),
                );
                if (saved == true) _snack(l10n.staffPinChanged);
              },
      ),
      IconButton(
        key: Key('toggle-staff-${s.id}'),
        icon: Icon(
          s.isActive ? Icons.person_off_outlined : Icons.person_outline,
        ),
        tooltip: s.isActive ? l10n.staffDeactivate : l10n.staffReactivate,
        onPressed: () => _setActive(s, !s.isActive),
      ),
    ];
  }
}

/// Initials on a color that stays the same for the same person.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.size, this.faded = false});

  final String name;
  final double size;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: faded ? BoColors.disabled : adminAvatarColor(name),
        shape: BoxShape.circle,
      ),
      child: Text(
        adminInitials(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}
