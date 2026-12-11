import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Every half hour the counter hands orders over, 07:00 to 19:30.
final pickupSlots = [
  for (var h = 7; h < 20; h++) ...['${_two(h)}:00', '${_two(h)}:30'],
];

/// Pickup time as buttons (M25): bakery pickups are almost always on the
/// hour or half hour, so it is one tap and can't be mistyped. "Otra hora…"
/// opens a clock for the odd one, like 10:45.
class PickupTimePicker extends StatelessWidget {
  const PickupTimePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.columns = 10,
  });

  final String? value;
  final ValueChanged<String> onChanged;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final custom = value != null && !pickupSlots.contains(value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            const gap = 8.0;
            final w = (c.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final s in pickupSlots)
                  SizedBox(
                    width: w,
                    height: 46,
                    child: _SlotButton(
                      key: Key('slot-$s'),
                      label: s,
                      selected: s == value,
                      onTap: () => onChanged(s),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              height: 46,
              child: _SlotButton(
                key: const Key('slot-other'),
                icon: Icons.schedule,
                label: custom ? value! : l10n.pdOtherTime,
                selected: custom,
                onTap: () async {
                  final t = await showDialog<String>(
                    context: context,
                    builder: (_) => PickupClockDialog(initial: value),
                  );
                  if (t != null) onChanged(t);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SlotButton extends StatelessWidget {
  const _SlotButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.primaryAmber : AppColors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(
        color: selected ? AppColors.primaryAmber : AppColors.surfaceHighlight,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: icon == null ? 4 : 12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Hour and minutes with − and +, big enough for a finger. Minutes move in
/// fives. Pops "HH:MM".
class PickupClockDialog extends StatefulWidget {
  const PickupClockDialog({super.key, this.initial});

  final String? initial;

  @override
  State<PickupClockDialog> createState() => _PickupClockDialogState();
}

class _PickupClockDialogState extends State<PickupClockDialog> {
  late int _h;
  late int _m;

  @override
  void initState() {
    super.initState();
    final parts = (widget.initial ?? '10:00').split(':');
    _h = int.tryParse(parts.first) ?? 10;
    _m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    _m = (_m ~/ 5) * 5;
  }

  Widget _stepper(
    String label,
    String value,
    VoidCallback minus,
    VoidCallback plus,
    String keyName,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: const TextStyle(color: AppColors.textMuted)),
      const SizedBox(height: 6),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundButton(
            key: Key('clock-$keyName-minus'),
            icon: Icons.remove,
            onTap: minus,
          ),
          SizedBox(
            width: 84,
            child: Text(
              value,
              key: Key('clock-$keyName'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
            ),
          ),
          _RoundButton(
            key: Key('clock-$keyName-plus'),
            icon: Icons.add,
            onTap: plus,
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      key: const Key('pickup-clock'),
      title: Text(l10n.pdClockTitle),
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepper(
            l10n.pdHour,
            _two(_h),
            () => setState(() => _h = (_h + 23) % 24),
            () => setState(() => _h = (_h + 1) % 24),
            'hour',
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 22, 8, 0),
            child: Text(
              ':',
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
            ),
          ),
          _stepper(
            l10n.pdMinute,
            _two(_m),
            () => setState(() => _m = (_m + 55) % 60),
            () => setState(() => _m = (_m + 5) % 60),
            'minute',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('clock-accept'),
          onPressed: () => Navigator.of(context).pop('${_two(_h)}:${_two(_m)}'),
          child: Text(l10n.pdAccept),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 60,
    height: 60,
    child: Material(
      color: AppColors.backgroundDeep,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Icon(icon, size: 28),
      ),
    ),
  );
}
