import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

/// The parts of a screen a tour points at (M31). A screen wraps a part in
/// `KeyedSubtree(key: TourTargets.of('till.grid'), child: …)`; a tour
/// step names it. Each id is on screen once at most.
class TourTargets {
  TourTargets._();

  static final _keys = <String, GlobalKey>{};

  static GlobalKey of(String id) =>
      _keys.putIfAbsent(id, () => GlobalKey(debugLabel: 'tour-$id'));

  static BuildContext? contextOf(String id) => _keys[id]?.currentContext;

  /// Where [id] is on screen now, or null when it isn't showing.
  static Rect? rectOf(String id) {
    final box = _keys[id]?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

class TourStep {
  const TourStep({
    required this.target,
    required this.title,
    required this.body,
    this.note,
  });

  /// A [TourTargets] id; a part that isn't on screen gets the card alone,
  /// in the middle.
  final String target;
  final String title;
  final String body;

  /// A detail under [body], in a soft box (a limit, a rule).
  final String? note;
}

enum TourEnd { finished, skipped }

/// Shows [steps] one at a time over the screen: the rest darkened, the part
/// ringed, a card with what it is for. [header] heads each card ("Inventario"),
/// [skipLabel] is "Saltar recorrido" or "Ahora no"; [large] is the tablet's
/// bigger type. Always skippable.
Future<TourEnd> showTour(
  BuildContext context, {
  required List<TourStep> steps,
  required String header,
  required String skipLabel,
  String? doneLabel,
  bool large = false,
}) async {
  if (steps.isEmpty) return TourEnd.finished;
  final end = await showGeneralDialog<TourEnd>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    barrierLabel: header,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, _, _) => _Tour(
      steps: steps,
      header: header,
      skipLabel: skipLabel,
      doneLabel: doneLabel,
      large: large,
    ),
  );
  return end ?? TourEnd.skipped;
}

class _Tour extends StatefulWidget {
  const _Tour({
    required this.steps,
    required this.header,
    required this.skipLabel,
    required this.doneLabel,
    required this.large,
  });

  final List<TourStep> steps;
  final String header;
  final String skipLabel;
  final String? doneLabel;
  final bool large;

  @override
  State<_Tour> createState() => _TourState();
}

class _TourState extends State<_Tour> {
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  /// Scrolls the step's part into view (a menu item further down), then
  /// rings it where it ends up.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final target = TourTargets.contextOf(widget.steps[_i].target);
      if (target == null || !target.mounted) return;
      await Scrollable.ensureVisible(
        target,
        alignment: 0.5,
        duration: const Duration(milliseconds: 200),
      );
      if (mounted) setState(() {});
    });
  }

  void _go(int i) {
    setState(() => _i = i);
    _reveal();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final step = widget.steps[_i];
    final last = _i == widget.steps.length - 1;
    final hole = TourTargets.rectOf(step.target)?.inflate(6);
    final cardW = math.min(widget.large ? 420.0 : 380.0, size.width - 32);
    final scale = widget.large ? 1.15 : 1.0;

    // Beside a narrow part, else below it if there is room, else above,
    // else beside it anyway.
    double left;
    double top;
    final cardH = (widget.large ? 380.0 : 320.0) + (step.note == null ? 0 : 90);
    if (hole == null) {
      left = (size.width - cardW) / 2;
      top = math.max(16, (size.height - cardH) / 2);
    } else if (hole.width < size.width / 3 &&
        size.width - hole.right > cardW + 32) {
      // A narrow part on the side (a menu item): the card beside it, at
      // the same height for every item, so "Siguiente" stays put.
      left = hole.right + 16;
      top = (size.height - cardH) / 3;
    } else if (size.height - hole.bottom > cardH + 16) {
      left = hole.left;
      top = hole.bottom + 14;
    } else if (hole.top > cardH + 16) {
      left = hole.left;
      top = hole.top - cardH - 14;
    } else {
      final roomRight = size.width - hole.right > cardW + 16;
      left = roomRight ? hole.right + 14 : hole.left - cardW - 14;
      top = hole.top;
    }
    left = left.clamp(16, math.max(16, size.width - cardW - 16));
    top = top.clamp(16, math.max(16, size.height - cardH - 16));

    final card = Material(
      key: const Key('tour-card'),
      color: Colors.white,
      elevation: 12,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: EdgeInsets.all(20 * scale),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tourStepOf(widget.header, _i + 1, widget.steps.length),
              style: TextStyle(
                fontSize: 12 * scale,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AppColors.primaryAmberHover,
              ),
            ),
            SizedBox(height: 8 * scale),
            Text(
              step.title,
              key: const Key('tour-title'),
              style: TextStyle(
                fontSize: 18 * scale,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1C1917),
              ),
            ),
            SizedBox(height: 8 * scale),
            Text(
              step.body,
              style: TextStyle(
                fontSize: 14 * scale,
                height: 1.45,
                color: const Color(0xFF44403C),
              ),
            ),
            if (step.note != null) ...[
              SizedBox(height: 10 * scale),
              Container(
                key: const Key('tour-note'),
                width: double.infinity,
                padding: EdgeInsets.all(10 * scale),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAF9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  step.note!,
                  style: TextStyle(
                    fontSize: 13 * scale,
                    height: 1.4,
                    color: const Color(0xFF57534E),
                  ),
                ),
              ),
            ],
            SizedBox(height: 14 * scale),
            Row(
              children: [
                for (var k = 0; k < widget.steps.length; k++)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    width: k == _i ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: k == _i
                          ? AppColors.primaryAmber
                          : const Color(0xFFE7E5E4),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12 * scale),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              overflowSpacing: 4,
              children: [
                TextButton(
                  key: const Key('tour-skip'),
                  onPressed: () => Navigator.of(context).pop(TourEnd.skipped),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF57534E),
                    minimumSize: Size(0, 44 * scale),
                  ),
                  child: Text(
                    widget.skipLabel,
                    style: TextStyle(fontSize: 14 * scale),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_i > 0) ...[
                      OutlinedButton(
                        key: const Key('tour-back'),
                        onPressed: () => _go(_i - 1),
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(0, 44 * scale),
                        ),
                        child: Text(
                          l10n.tourBack,
                          style: TextStyle(fontSize: 14 * scale),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    FilledButton(
                      key: const Key('tour-next'),
                      onPressed: () => last
                          ? Navigator.of(context).pop(TourEnd.finished)
                          : _go(_i + 1),
                      style: FilledButton.styleFrom(
                        minimumSize: Size(0, 44 * scale),
                      ),
                      child: Text(
                        last
                            ? (widget.doneLabel ?? l10n.tourDone)
                            : l10n.tourNext,
                        style: TextStyle(
                          fontSize: 14 * scale,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _Dim(hole))),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 200),
          left: left,
          top: top,
          width: cardW,
          child: card,
        ),
      ],
    );
  }
}

/// The darkened screen with a ringed hole over the part.
class _Dim extends CustomPainter {
  _Dim(this.hole);

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Path()..addRect(Offset.zero & size);
    final dim = Paint()..color = const Color(0x991C1917);
    if (hole == null) {
      canvas.drawPath(all, dim);
      return;
    }
    final r = RRect.fromRectAndRadius(hole!, const Radius.circular(14));
    canvas.drawPath(
      Path.combine(PathOperation.difference, all, Path()..addRRect(r)),
      dim,
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = AppColors.primaryAmber,
    );
  }

  @override
  bool shouldRepaint(_Dim old) => old.hole != hole;
}
