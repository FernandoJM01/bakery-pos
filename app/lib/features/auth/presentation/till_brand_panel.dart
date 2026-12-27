import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:bakery_pos/core/theme/brand_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client_provider.dart';
import '../../../core/api/fake/fake_demo_catalog.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../l10n/app_localizations.dart';
import '../../till_catalog/data/photo_cache.dart';
import '../../till_catalog/data/till_catalog_repository.dart';

/// One slide: a product photo already on this till, and the product's name.
typedef BrandSlide = ({Uint8List bytes, String name});

/// Up to [TillBrandPanel.maxSlides] product photos for the sign-in panel,
/// taken from the catalog this till already keeps. Works offline: photos
/// not cached yet are skipped, and none at all leaves the warm background.
final brandSlidesProvider = FutureProvider.autoDispose<List<BrandSlide>>((
  ref,
) async {
  final catalog = await ref.watch(tillCatalogProvider.future);
  final cache = ref.read(photoCacheProvider);
  final slides = <BrandSlide>[];
  for (final p in catalog.products) {
    final id = p.photoId;
    if (id == null) continue;
    final bytes = await cache.get(id);
    if (bytes == null) continue;
    slides.add((bytes: bytes, name: p.name));
    if (slides.length >= TillBrandPanel.maxSlides) break;
  }
  // The web demo has no synced catalog photos: use its own demo pictures.
  if (slides.isEmpty && kIsWeb && useFakeApi) {
    for (var i = 0; i < demoProducts.length; i++) {
      final bytes = await cache.get(demoPhotoId(i));
      if (bytes == null) continue;
      slides.add((bytes: bytes, name: demoProducts[i].name));
      if (slides.length >= TillBrandPanel.maxSlides) break;
    }
  }
  return slides;
});

/// The left side of the till's sign-in screen (design A1, chosen by
/// Fernando on 11 Dec 2026): the bakery's own bread in a slow slideshow,
/// each photo zooming in gently and fading into the next, with the branch,
/// the clock and the date over it. Motion stops when the device asks for
/// reduced motion.
class TillBrandPanel extends ConsumerStatefulWidget {
  const TillBrandPanel({super.key});

  static const maxSlides = 6;
  static const slideDuration = Duration(seconds: 6);
  static const fadeDuration = Duration(milliseconds: 1200);

  @override
  ConsumerState<TillBrandPanel> createState() => _TillBrandPanelState();
}

class _TillBrandPanelState extends ConsumerState<TillBrandPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: TillBrandPanel.slideDuration,
  );
  Timer? _clock;
  DateTime _now = DateTime.now();
  int _index = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _slide.addStatusListener((status) {
      if (status == AnimationStatus.completed && _count > 1) {
        setState(() => _index = (_index + 1) % _count);
        _slide.forward(from: 0);
      }
    });
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _slide.dispose();
    super.dispose();
  }

  void _syncMotion(int count, bool reduceMotion) {
    _count = count;
    if (_index >= count) _index = 0;
    final shouldRun = count > 0 && !reduceMotion;
    if (shouldRun && !_slide.isAnimating) {
      _slide.forward(from: 0);
    } else if (!shouldRun && _slide.isAnimating) {
      _slide.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ml = MaterialLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final slides = ref.watch(brandSlidesProvider).value ?? const [];
    final branch = ref.watch(enrolledBranchNameProvider).value;
    _syncMotion(slides.length, reduceMotion);

    final time = ml.formatTimeOfDay(
      TimeOfDay.fromDateTime(_now),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final date = ml.formatFullDate(_now);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Warm background, also what shows before any photo is cached.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(accent, Colors.black, 0.45)!, accent],
              ),
            ),
          ),
          if (slides.isEmpty)
            Center(
              child: Icon(
                Icons.bakery_dining_rounded,
                size: 160,
                color: Colors.white.withValues(alpha: 0.18),
              ),
            )
          else
            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : TillBrandPanel.fadeDuration,
              child: AnimatedBuilder(
                key: ValueKey(_index),
                animation: _slide,
                builder: (context, child) => Transform.scale(
                  scale: reduceMotion ? 1.0 : 1.02 + 0.12 * _slide.value,
                  child: child,
                ),
                child: Image.memory(
                  slides[_index].bytes,
                  key: Key('brand-slide-$_index'),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  gaplessPlayback: true,
                ),
              ),
            ),
          // Darker at the top and bottom so the words always read.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.28, 0.45, 1],
                colors: [
                  Color(0x8C1C1917),
                  Color(0x001C1917),
                  Color(0x001C1917),
                  Color(0xE01C1917),
                ],
              ),
            ),
          ),
          SafeArea(
            right: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandLogo(size: 44, radius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          branch ?? l10n.appTitle,
                          key: const Key('brand-branch'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      time,
                      key: const Key('brand-clock'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 84,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date,
                    style: const TextStyle(
                      color: Color(0xFFF5F5F4),
                      fontSize: 17,
                    ),
                  ),
                  if (slides.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      l10n.loginFreshBaked(slides[_index].name),
                      key: const Key('brand-caption'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (slides.length > 1) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < slides.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _ProgressDash(
                                animation: _slide,
                                state: i < _index
                                    ? _Dash.done
                                    : i == _index
                                    ? _Dash.current
                                    : _Dash.next,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Dash { done, current, next }

class _ProgressDash extends StatelessWidget {
  const _ProgressDash({required this.animation, required this.state});

  final Animation<double> animation;
  final _Dash state;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: 24,
        height: 4,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) => LinearProgressIndicator(
            value: switch (state) {
              _Dash.done => 1,
              _Dash.next => 0,
              _Dash.current => animation.value,
            },
            backgroundColor: Colors.white.withValues(alpha: 0.35),
            valueColor: const AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      ),
    );
  }
}
