import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/edition/edition.dart';
import '../../../core/money/money.dart';
import '../../../core/onboarding/tour.dart';
import '../../../core/onboarding/tutorials_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/till_auth_service.dart';
import '../../auth/domain/till_auth_state.dart';
import '../../cash/data/cash_rules_store.dart';
import '../../cash/domain/cash_rules.dart';
import 'till_tours.dart';

/// One thing that is new in this release of the Caja («Novedades»): a
/// line on the welcome card, and a step that rings the real button.
class NewsItem {
  const NewsItem({
    required this.icon,
    required this.title,
    required this.line,
    required this.step,
  });

  final IconData icon;
  final String title;
  final String line;
  final TourStep step;
}

/// What's new for this person in [Tutorials.tillNews], only what their role
/// and this tablet's edition can use (Light has no Pedidos).
List<NewsItem> tillNewsItems(
  AppLocalizations l10n, {
  required TillSession session,
  required EditionCapabilities caps,
  required CashRules rules,
}) {
  final sells = session.hasPermission('sale.create');
  final limit = formatCents(rules.cashOutNoPinLimitCents);
  return [
    if (sells && session.hasPermission('stock.waste'))
      NewsItem(
        icon: Icons.shopping_bag_outlined,
        title: l10n.newsMermaTitle,
        line: l10n.newsMermaLine,
        step: TourStep(
          target: 'till.merma',
          title: l10n.newsMermaStep,
          body: l10n.newsMermaBody,
          note: l10n.newsMermaNote(
            rules.mermaPieceLimit,
            formatCents(rules.mermaValueLimitCents),
          ),
        ),
      ),
    if (sells)
      NewsItem(
        icon: Icons.inventory_2_outlined,
        title: l10n.newsBagsTitle,
        line: l10n.newsBagsLine,
        step: TourStep(
          target: 'till.bags',
          title: l10n.newsBagsStep,
          body: l10n.newsBagsBody,
          note: l10n.newsBagsNote,
        ),
      ),
    if (session.hasPermission('cash.open_shift') &&
        !session.hasPermission('cash.movement') &&
        rules.cashOutNoPinLimitCents > 0)
      NewsItem(
        icon: Icons.payments_outlined,
        title: l10n.newsCashTitle,
        line: l10n.newsCashLine(limit),
        step: TourStep(
          target: 'till.nav.cash',
          title: l10n.newsCashStep,
          body: l10n.newsCashBody(limit),
          note: l10n.newsCashNote,
        ),
      ),
    if (caps.orders && session.hasPermission('orders.pickup'))
      NewsItem(
        icon: Icons.receipt_long_outlined,
        title: l10n.newsOrdersTitle,
        line: l10n.newsOrdersLine,
        step: TourStep(
          target: 'till.nav.orders',
          title: l10n.newsOrdersStep,
          body: l10n.newsOrdersBody,
          note: l10n.newsOrdersNote,
        ),
      ),
  ];
}

/// How many «Novedades» the signed-in person hasn't seen yet: the orange
/// dot on the "?" button. 0 once seen.
final tillNewsPendingProvider = NotifierProvider<TillNewsPending, int>(
  TillNewsPending.new,
);

class TillNewsPending extends Notifier<int> {
  @override
  int build() {
    // A new person signs in: unknown until their check runs.
    ref.watch(tillSessionProvider.select((s) => s?.staff.id));
    return 0;
  }

  void set(int count) => state = count;
}

Future<List<NewsItem>> _itemsFor(WidgetRef ref, AppLocalizations l10n) async {
  final session = ref.read(tillSessionProvider);
  if (session == null) return const [];
  final rules = await ref.read(cashRulesProvider.future);
  return tillNewsItems(
    l10n,
    session: session,
    caps: ref.read(capabilitiesProvider),
    rules: rules,
  );
}

/// The «Novedades» steps over the real screen; seen once they open them,
/// finished or not (the "?" menu shows them again).
Future<void> runTillNewsTour(BuildContext context, WidgetRef ref) async {
  final session = ref.read(tillSessionProvider);
  if (session == null) return;
  final l10n = AppLocalizations.of(context)!;
  final items = await _itemsFor(ref, l10n);
  if (items.isEmpty || !context.mounted) return;
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  await showTour(
    context,
    steps: [for (final i in items) i.step],
    header: l10n.newsHeader,
    skipLabel: l10n.tourLater,
    doneLabel: l10n.tourTillStart,
    large: true,
  );
  await ref
      .read(tillTutorialsProvider)
      .markSeen(session.staff.id, Tutorials.tillNews);
  if (ref.read(tillSessionProvider)?.staff.id == session.staff.id) {
    ref.read(tillNewsPendingProvider.notifier).set(0);
  }
}

/// After signing in, on the sale screen. Someone new gets the sale tour,
/// which already covers today's screen, so the news counts as seen (never
/// two tours in a row). Everyone else who hasn't seen this release's news
/// gets the welcome card; «Después» brings it back at the next sign-in.
Future<void> startTillToursIfDue(BuildContext context, WidgetRef ref) async {
  final session = ref.read(tillSessionProvider);
  if (session == null || !session.hasPermission('sale.create')) return;
  final tutorials = ref.read(tillTutorialsProvider);
  final id = session.staff.id;
  bool same() => ref.read(tillSessionProvider)?.staff.id == id;

  if (await tutorials.due(id, Tutorials.tillSale)) {
    if (!context.mounted || !same()) return;
    await runTillSaleTour(context, ref);
    await tutorials.markSeen(id, Tutorials.tillNews);
    return;
  }
  if (!await tutorials.due(id, Tutorials.tillNews)) return;
  if (!context.mounted || !same()) return;
  final l10n = AppLocalizations.of(context)!;
  final items = await _itemsFor(ref, l10n);
  if (items.isEmpty || !context.mounted || !same()) return;
  ref.read(tillNewsPendingProvider.notifier).set(items.length);
  final go = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        NewsWelcomeDialog(name: session.staff.displayName, items: items),
  );
  if (go == true && context.mounted && same()) {
    await runTillNewsTour(context, ref);
  }
}

/// The «Novedades» welcome card: what's new, then "Ver dónde están" or
/// "Después".
class NewsWelcomeDialog extends StatelessWidget {
  const NewsWelcomeDialog({super.key, required this.name, required this.items});

  final String name;
  final List<NewsItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Dialog(
      key: const Key('news-welcome'),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 28, 32, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.newsWelcomeLabel(Tutorials.tillNewsVersion),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  color: AppColors.primaryAmberHover,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.newsWelcomeTitle(items.length, name),
                style: const TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAF9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.amberGlow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(item.icon, color: AppColors.primaryAmber),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                item.line,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton(
                        key: const Key('news-show-me'),
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          l10n.newsShowMe,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      key: const Key('news-later'),
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        l10n.newsLater,
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l10n.newsFootnote,
                style: const TextStyle(
                  fontSize: 13.5,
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

/// The "?" button's menu: «Novedades» (with what's pending) and the sale
/// tour.
class TillHelpButton extends ConsumerWidget {
  const TillHelpButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final pending = ref.watch(tillNewsPendingProvider);
    Widget entry(String title, String detail, {Widget? trailing}) => Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                detail,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing],
      ],
    );
    return PopupMenuButton<String>(
      key: TourTargets.of('till.help'),
      tooltip: l10n.tillHelpTooltip,
      constraints: const BoxConstraints(minWidth: 340, maxWidth: 380),
      onSelected: (v) {
        if (v == 'news') {
          runTillNewsTour(context, ref);
        } else {
          runTillSaleTour(context, ref);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          key: const Key('help-news'),
          value: 'news',
          height: 64,
          child: entry(
            l10n.helpMenuNews(Tutorials.tillNewsVersion),
            l10n.helpMenuNewsDetail,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: pending > 0
                    ? AppColors.primaryAmber
                    : const Color(0xFFF5F5F4),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                pending > 0
                    ? l10n.helpMenuNewsCount(pending)
                    : l10n.helpMenuNewsSeen,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: pending > 0 ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
        PopupMenuItem(
          key: const Key('help-sale-tour'),
          value: 'sale',
          height: 64,
          child: entry(l10n.helpMenuSale, l10n.helpMenuSaleDetail),
        ),
      ],
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.help_outline_rounded),
            if (pending > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  key: const Key('help-news-dot'),
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAmber,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
