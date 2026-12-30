import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Below this width the back office uses its phone layout: a bar of
/// sections at the bottom, lists instead of tables, filters in a sheet and
/// forms on the whole screen.
const double adminPhoneBreakpoint = 600;

bool isAdminPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < adminPhoneBreakpoint;

/// Space around a page's content: tighter on a phone.
EdgeInsets adminPagePadding(BuildContext context) => isAdminPhone(context)
    ? const EdgeInsets.fromLTRB(16, 12, 16, 24)
    : const EdgeInsets.all(24);

/// A page's title with its buttons. On a phone the section's name is
/// already in the top bar, so the title is left out and the buttons sit on
/// their own row.
class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.title,
    this.actions = const [],
    this.subtitle,
    this.titleKey,
  });

  final String title;
  final List<Widget> actions;
  final Widget? subtitle;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) {
    if (isAdminPhone(context)) {
      if (actions.isEmpty && subtitle == null) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?subtitle,
          if (subtitle != null && actions.isNotEmpty) const SizedBox(height: 8),
          if (actions.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: actions,
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                key: titleKey,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.4,
                  color: BoColors.ink,
                ),
              ),
            ),
            for (final a in actions) ...[const SizedBox(width: 8), a],
          ],
        ),
        if (subtitle != null) ...[const SizedBox(height: 6), subtitle!],
      ],
    );
  }
}

/// Lays out [count] tiles in rows: [wide] per row on a computer, two per
/// row on a phone, all the same width.
class AdminTileGrid extends StatelessWidget {
  const AdminTileGrid({
    super.key,
    required this.children,
    this.wide = 4,
    this.spacing = 12,
  });

  final List<Widget> children;
  final int wide;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final perRow = c.maxWidth < adminPhoneBreakpoint
            ? 2
            : c.maxWidth < 900
            ? (wide > 2 ? 2 : wide)
            : wide;
        final w = (c.maxWidth - spacing * (perRow - 1)) / perRow;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final t in children) SizedBox(width: w, child: t)],
        );
      },
    );
  }
}

/// One row of a list on a phone, in place of a table row: a main line and
/// a grey line on the left, an amount and a status on the right.
class AdminListRow extends StatelessWidget {
  const AdminListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingBelow,
    this.leading,
    this.onTap,
    this.selected = false,
    this.showDivider = true,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final Widget? trailingBelow;
  final Widget? leading;
  final VoidCallback? onTap;
  final bool selected;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? BoColors.accentSoft : BoColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: showDivider
              ? const BoxDecoration(
                  border: Border(top: BorderSide(color: BoColors.divider)),
                )
              : null,
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: BoColors.ink,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: BoColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null || trailingBelow != null) ...[
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (trailing != null)
                      Text(
                        trailing!,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: BoColors.ink,
                        ),
                      ),
                    if (trailing != null && trailingBelow != null)
                      const SizedBox(height: 4),
                    ?trailingBelow,
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// On a computer, the filters in a row as they are. On a phone, a
/// "Filtros" button with how many are on, that opens them in a sheet from
/// the bottom; the sheet follows the page as filters change.
class AdminFilterBar extends StatefulWidget {
  const AdminFilterBar({
    super.key,
    required this.builder,
    this.activeCount = 0,
    this.leading,
    this.onClear,
    this.resultLabel,
  });

  /// The filter controls. Called again each time the page changes.
  final WidgetBuilder builder;

  /// Filters that differ from the default, shown on the button.
  final int activeCount;

  /// Shown beside the button on a phone, such as a search box.
  final Widget? leading;

  /// "Quitar todos" in the sheet.
  final VoidCallback? onClear;

  /// The sheet's button, such as "Ver 822 ventas".
  final String? resultLabel;

  @override
  State<AdminFilterBar> createState() => _AdminFilterBarState();
}

class _AdminFilterBarState extends State<AdminFilterBar> {
  final _changes = ValueNotifier<int>(0);

  @override
  void didUpdateWidget(covariant AdminFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Let an open sheet draw the new state after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _changes.value++;
    });
  }

  @override
  void dispose() {
    _changes.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: BoColors.surface,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.85,
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: _changes,
            builder: (_, _, _) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                key: const Key('admin-filter-sheet'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.adminFilters,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (widget.onClear != null && widget.activeCount > 0)
                        TextButton(
                          onPressed: widget.onClear,
                          child: Text(l10n.adminFiltersClear),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: widget.builder(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('admin-filter-sheet-done'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.of(sheet).pop(),
                    child: Text(widget.resultLabel ?? l10n.adminFiltersDone),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isAdminPhone(context)) return widget.builder(context);
    final l10n = AppLocalizations.of(context)!;
    final button = OutlinedButton.icon(
      key: const Key('admin-filter-button'),
      onPressed: _open,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        backgroundColor: BoColors.surface,
        foregroundColor: BoColors.ink,
        side: const BorderSide(color: BoColors.border),
        shape: const StadiumBorder(),
      ),
      icon: const Icon(Icons.tune, size: 18),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.adminFilters),
          if (widget.activeCount > 0) ...[
            const SizedBox(width: 6),
            Container(
              constraints: const BoxConstraints(minWidth: 20),
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BoColors.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                widget.activeCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Row(
      children: [
        if (widget.leading != null) ...[
          Expanded(child: widget.leading!),
          const SizedBox(width: 8),
        ] else
          const Spacer(),
        button,
      ],
    );
  }
}

/// A form or detail window: on a computer a box of at most [maxWidth]; on a
/// phone the whole screen, so nothing is squeezed.
class AdminDialog extends StatelessWidget {
  const AdminDialog({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.maxHeight,
  });

  final Widget child;
  final double maxWidth;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    if (isAdminPhone(context)) {
      return Dialog.fullscreen(backgroundColor: BoColors.surface, child: child);
    }
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: maxHeight ?? double.infinity,
        ),
        child: child,
      ),
    );
  }
}

/// A section's top bar. On a phone the frame's bar already names the
/// section, so this keeps only the section's buttons (in a row that slides
/// sideways when they don't fit) and its tabs.
PreferredSizeWidget? adminSectionBar(
  BuildContext context, {
  required Widget title,
  List<Widget> actions = const [],
  PreferredSizeWidget? bottom,
}) {
  if (!isAdminPhone(context)) {
    return AppBar(title: title, actions: actions, bottom: bottom);
  }
  if (actions.isEmpty && bottom == null) return null;
  return AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: actions.isEmpty ? 0 : 56,
    titleSpacing: 8,
    title: actions.isEmpty
        ? null
        : Align(
            alignment: Alignment.centerRight,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(mainAxisSize: MainAxisSize.min, children: actions),
            ),
          ),
    bottom: bottom,
  );
}
