import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How a back office list is shown: cards with pictures, or a table.
enum AdminView { cards, table }

/// Where the last chosen view of each section is kept. Reads are
/// synchronous so a screen opens in the remembered view with no flicker.
abstract class AdminViewStore {
  String? read(String key);
  void write(String key, String value);
}

/// Keeps choices for this run only; the default, and what tests use.
class MemoryAdminViewStore implements AdminViewStore {
  MemoryAdminViewStore([Map<String, String>? initial])
    : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? read(String key) => _values[key];

  @override
  void write(String key, String value) => _values[key] = value;
}

/// Keeps choices in the browser (or device) between visits.
class PrefsAdminViewStore implements AdminViewStore {
  PrefsAdminViewStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  void write(String key, String value) => _prefs.setString(key, value);
}

final adminViewStoreProvider = Provider<AdminViewStore>(
  (ref) => MemoryAdminViewStore(),
);

/// Starts on cards; afterwards the last choice for [section].
class AdminViewNotifier extends Notifier<AdminView> {
  AdminViewNotifier(this.section);

  final String section;

  String get _key => 'bo_view_$section';

  @override
  AdminView build() {
    final saved = ref.read(adminViewStoreProvider).read(_key);
    return saved == AdminView.table.name ? AdminView.table : AdminView.cards;
  }

  void set(AdminView view) {
    state = view;
    ref.read(adminViewStoreProvider).write(_key, view.name);
  }
}

final adminViewProvider =
    NotifierProvider.family<AdminViewNotifier, AdminView, String>(
      AdminViewNotifier.new,
    );

/// The Tarjetas | Tabla switch for one section.
class AdminViewToggle extends ConsumerWidget {
  const AdminViewToggle({super.key, required this.section});

  final String section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A phone always shows its own list, so there is nothing to switch.
    if (MediaQuery.sizeOf(context).width < 600) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final view = ref.watch(adminViewProvider(section));
    void pick(AdminView v) =>
        ref.read(adminViewProvider(section).notifier).set(v);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: BoColors.hover,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Segment(
            key: const Key('view-toggle-cards'),
            icon: Icons.grid_view_rounded,
            label: l10n.adminViewCards,
            selected: view == AdminView.cards,
            onTap: () => pick(AdminView.cards),
          ),
          const SizedBox(width: 2),
          _Segment(
            key: const Key('view-toggle-table'),
            icon: Icons.view_list_rounded,
            label: l10n.adminViewTable,
            selected: view == AdminView.table,
            onTap: () => pick(AdminView.table),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? BoColors.ink : BoColors.muted;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? BoColors.surface : Colors.transparent,
        elevation: selected ? 1 : 0,
        shadowColor: const Color(0x33000000),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            height: 34,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A grid of cards that are all the same width and height, whatever their
/// pictures or text, laid out to fill the width.
class AdminCardGrid extends StatelessWidget {
  const AdminCardGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.minCardWidth,
    required this.cardHeight,
    this.spacing = 16,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double minCardWidth;
  final double cardHeight;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + spacing) / (minCardWidth + spacing))
            .floor()
            .clamp(1, 12);
        final cardWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < itemCount; i++)
              SizedBox(
                width: cardWidth,
                height: cardHeight,
                child: itemBuilder(context, i),
              ),
          ],
        );
      },
    );
  }
}

/// A white card with a soft border that lifts a little under the pointer.
class AdminCard extends StatefulWidget {
  const AdminCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  State<AdminCard> createState() => _AdminCardState();
}

class _AdminCardState extends State<AdminCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: BoColors.surface,
          borderRadius: radius,
          border: Border.all(color: BoColors.border),
          boxShadow: _hover
              ? const [
                  BoxShadow(
                    color: Color(0x141C1917),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// A fixed-size picture box: the photo fills it (cropped, never stretched);
/// with no photo, or one that fails, a tint with an icon or initials.
class AdminPhoto extends StatelessWidget {
  const AdminPhoto({
    super.key,
    this.url,
    this.color = BoColors.accentSoft,
    this.foreground = BoColors.accentInk,
    this.icon,
    this.initials,
    this.radius = 10,
    this.greyed = false,
  });

  final String? url;
  final Color color;
  final Color foreground;
  final IconData? icon;
  final String? initials;
  final double radius;
  final bool greyed;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: color,
      child: Center(
        child: initials != null
            ? Text(
                initials!,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              )
            : Icon(icon ?? Icons.image_outlined, color: foreground),
      ),
    );
    Widget child = url == null
        ? fallback
        : Image.network(
            url!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => fallback,
          );
    if (greyed) {
      child = Opacity(
        opacity: 0.6,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            0.33, 0.33, 0.33, 0, 0, //
            0.33, 0.33, 0.33, 0, 0, //
            0.33, 0.33, 0.33, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: child,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.expand(child: child),
    );
  }
}

/// Two letters for an avatar: "Ana López" → "AL", "Bolillo" → "BO".
String adminInitials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.length > 2)
      .toList();
  if (words.length >= 2) return (words[0][0] + words[1][0]).toUpperCase();
  final w = words.isEmpty ? name.trim() : words.first;
  if (w.isEmpty) return '?';
  return w.substring(0, w.length < 2 ? w.length : 2).toUpperCase();
}

/// A steady color per name, so a person's avatar keeps its color. Warm
/// tones only: the Claro palette has no blue.
Color adminAvatarColor(String key) {
  const colors = [
    Color(0xFFC2410C),
    Color(0xFF9A3412),
    Color(0xFFB45309),
    Color(0xFF854D0E),
    Color(0xFFBE185D),
    Color(0xFF15803D),
    Color(0xFF57534E),
    Color(0xFF9F1239),
  ];
  var h = 0;
  for (final c in key.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return colors[h % colors.length];
}

/// Wraps a table in the rounded, bordered frame every list shares.
class AdminTableFrame extends StatelessWidget {
  const AdminTableFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BoColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
