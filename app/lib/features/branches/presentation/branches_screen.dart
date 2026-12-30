import 'package:bakery_pos/core/api/generated/models/branch.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/features/branches/domain/mexico_timezones.dart';
import 'package:bakery_pos/features/branches/presentation/branch_form_dialog.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/backoffice/common/admin_views.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BranchesScreen extends ConsumerWidget {
  const BranchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final branchesState = ref.watch(branchesServiceProvider);
    final view = ref.watch(adminViewProvider('branches'));

    Future<void> edit(Branch branch) async {
      final updated = await showDialog<bool>(
        context: context,
        builder: (_) => BranchEditDialog(branch: branch),
      );
      if (updated == true && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.branchesUpdateSuccess)));
      }
    }

    return Scaffold(
      appBar: adminSectionBar(
        context,

        title: Text(l10n.branchesTitle),
        actions: [
          IconButton(
            key: const Key('refresh-branches-button'),
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(branchesServiceProvider.notifier).refresh(),
          ),
          const SizedBox(width: AppDimensions.paddingSmall),
          Padding(
            padding: const EdgeInsets.only(right: AppDimensions.paddingMedium),
            child: ElevatedButton.icon(
              key: const Key('create-branch-button'),
              icon: const Icon(Icons.add),
              label: Text(l10n.branchesNew),
              onPressed: () async {
                final created = await showDialog<bool>(
                  context: context,
                  builder: (_) => const BranchCreateDialog(),
                );
                if (created == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.branchesCreateSuccess)),
                  );
                }
              },
            ),
          ),
        ],
      ),
      body: branchesState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.branchesErrorLoading,
                style: const TextStyle(color: BoColors.danger),
              ),
              const SizedBox(height: AppDimensions.paddingMedium),
              ElevatedButton(
                onPressed: () =>
                    ref.read(branchesServiceProvider.notifier).refresh(),
                child: Text(l10n.commonRetry),
              ),
            ],
          ),
        ),
        data: (branches) {
          if (branches.isEmpty) {
            return Center(
              child: Text(
                l10n.branchesEmpty,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }

          final Widget content;
          if (view == AdminView.cards) {
            content = AdminCardGrid(
              itemCount: branches.length,
              minCardWidth: 300,
              cardHeight: 188,
              itemBuilder: (context, i) => _BranchCard(
                branch: branches[i],
                onEdit: () => edit(branches[i]),
              ),
            );
          } else {
            content = AdminTableFrame(
              child: AdminTableScroll(
                child: DataTable(
                  key: const Key('branches-table'),
                  columnSpacing: 24.0,
                  horizontalMargin: 16.0,
                  columns: [
                    DataColumn(label: Text(l10n.branchesCode)),
                    DataColumn(label: Text(l10n.branchesName)),
                    DataColumn(label: Text(l10n.branchesAddress)),
                    DataColumn(label: Text(l10n.branchesTimezone)),
                    DataColumn(label: Text(l10n.branchesStatus)),
                    const DataColumn(label: SizedBox.shrink()),
                  ],
                  rows: [
                    for (final branch in branches)
                      DataRow(
                        cells: [
                          DataCell(
                            Text(
                              branch.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          DataCell(Text(branch.name)),
                          DataCell(Text(branch.address ?? '')),
                          DataCell(
                            Text(formatMexicoTimezone(branch.timezone, l10n)),
                          ),
                          DataCell(
                            AdminStatusChip(
                              label: branch.isActive
                                  ? l10n.branchesActive
                                  : l10n.branchesInactive,
                              tone: branch.isActive
                                  ? BoTone.success
                                  : BoTone.neutral,
                            ),
                          ),
                          DataCell(
                            IconButton(
                              key: Key('edit-branch-${branch.code}'),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: l10n.branchesEdit,
                              onPressed: () => edit(branch),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: AdminViewToggle(section: 'branches'),
                ),
                const SizedBox(height: AppDimensions.paddingMedium),
                content,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A branch as a card: a colored tile, name and code, status, address and
/// time zone, and an edit button.
class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch, required this.onEdit});

  final Branch branch;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final b = branch;
    final color = b.isActive ? adminAvatarColor(b.code) : BoColors.disabled;
    return AdminCard(
      key: Key('branch-card-${b.code}'),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: BoColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.code,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: BoColors.muted,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusChip(
                label: b.isActive ? l10n.branchesActive : l10n.branchesInactive,
                tone: b.isActive ? BoTone.success : BoTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _IconLine(
            icon: Icons.place_outlined,
            text: (b.address ?? '').isEmpty ? '—' : b.address!,
          ),
          const SizedBox(height: 6),
          _IconLine(
            icon: Icons.schedule_rounded,
            text: formatMexicoTimezone(b.timezone, l10n),
          ),
          const Spacer(),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              key: Key('edit-branch-${b.code}'),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: Text(l10n.adminEdit),
              onPressed: onEdit,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: BoColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, color: BoColors.muted),
          ),
        ),
      ],
    );
  }
}
