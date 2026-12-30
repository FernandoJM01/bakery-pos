import 'dart:convert';

import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/api/generated/models/quarantine_entry.dart';
import 'package:bakery_pos/core/api/generated/models/status.dart';
import 'package:bakery_pos/core/theme/backoffice_colors.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/backoffice/common/readable_fields.dart';
import 'package:bakery_pos/features/reports/presentation/bar_chart.dart';
import 'package:bakery_pos/features/reports/presentation/pulse_tab.dart';
import 'package:bakery_pos/features/sync_admin/data/sync_admin_service.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One till as Sincronización shows it (M29).
typedef SyncTill = ({
  String id,
  String name,
  String branchName,
  String health,
  DateTime? lastSeenAt,
  DateTime? lastPushAt,
  int? pending,
});

/// GET /v1/sync/overview: tills, the last 24 hours and the quarantine.
class SyncOverview {
  SyncOverview(Map<String, dynamic> j)
    : tills = [
        for (final t in (j['tills'] as List).cast<Map>())
          (
            id: t['deviceId'] as String,
            name: t['name'] as String,
            branchName: t['branchName'] as String,
            health: t['health'] as String,
            lastSeenAt: _date(t['lastSeenAt']),
            lastPushAt: _date(t['lastPushAt']),
            pending: t['pendingRecords'] as int?,
          ),
      ],
      byType = [
        for (final t in ((j['last24h'] as Map)['byType'] as List).cast<Map>())
          (
            type: t['type'] as String,
            applied: t['applied'] as int,
            quarantined: t['quarantined'] as int,
          ),
      ],
      byHour = [
        for (final h in ((j['last24h'] as Map)['byHour'] as List).cast<Map>())
          (
            hour: DateTime.parse(h['hour'] as String).toLocal(),
            count: h['count'] as int,
          ),
      ],
      open = (j['quarantine'] as Map)['open'] as int,
      resolved = (j['quarantine'] as Map)['resolved'] as int;

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.parse(v as String).toLocal();

  final List<SyncTill> tills;
  final List<({String type, int applied, int quarantined})> byType;
  final List<({DateTime hour, int count})> byHour;
  final int open;
  final int resolved;
}

final syncOverviewProvider = FutureProvider.autoDispose<SyncOverview>((
  ref,
) async {
  final res = await ref
      .read(dioProvider)
      .get<Map<String, dynamic>>('/v1/sync/overview');
  return SyncOverview(res.data!);
});

/// "hace 4 min", "hace 3 h", or the date.
String agoText(BuildContext context, DateTime? at) {
  final l10n = AppLocalizations.of(context)!;
  if (at == null) return l10n.syNothing;
  final d = DateTime.now().difference(at);
  if (d.inMinutes < 1) return l10n.syNow;
  if (d.inMinutes < 60) return l10n.syMinutesAgo(d.inMinutes);
  if (d.inHours < 24) return l10n.syHoursAgo(d.inHours);
  return formatAdminDateTime(at);
}

/// Back office Sincronización (M29): one answer up top (is everything on
/// the server?), a card per till, and what the server could not save as
/// an inbox in plain words. Owner only, under `settings.manage`.
class SyncAdminScreen extends ConsumerWidget {
  const SyncAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filter = ref.watch(quarantineFilterProvider);
    final list = ref.watch(quarantineListProvider(filter));
    final overview = ref.watch(syncOverviewProvider);
    final o = overview.value;
    final deviceNames = {for (final t in o?.tills ?? const []) t.id: t.name};

    final inbox = Card2(
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                CardTitle(l10n.syInbox),
                SegmentedButton<Status>(
                  key: const Key('quarantine-filter'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: Status.open,
                      label: Text(l10n.syInboxOpen(o?.open ?? 0)),
                    ),
                    ButtonSegment(
                      value: Status.resolved,
                      label: Text(l10n.syInboxResolved(o?.resolved ?? 0)),
                    ),
                    ButtonSegment(
                      value: Status.all,
                      label: Text(l10n.syncAdminFilterAll),
                    ),
                  ],
                  selected: {filter},
                  onSelectionChanged: (s) =>
                      ref.read(quarantineFilterProvider.notifier).set(s.first),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...list.when(
            data: (page) => [
              if (page.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: BoColors.success,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.syncAdminEmpty,
                        key: const Key('quarantine-empty'),
                      ),
                    ],
                  ),
                ),
              for (final e in page.items)
                _QuarantineCard(
                  key: Key('quarantine-${e.recordId}'),
                  entry: e,
                  deviceName: deviceNames[e.deviceId],
                  onResolve: () => _resolve(context, ref, filter, e),
                ),
              if (page.nextCursor != null)
                Center(
                  child: TextButton(
                    key: const Key('quarantine-load-more'),
                    onPressed: () => ref
                        .read(quarantineListProvider(filter).notifier)
                        .loadMore(),
                    child: Text(l10n.syncAdminLoadMore),
                  ),
                ),
            ],
            loading: () => [
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              Padding(
                padding: const EdgeInsets.all(16),
                child: AdminErrorBanner(message: commonAdminError(l10n, e)),
              ),
              Center(
                child: TextButton(
                  onPressed: () =>
                      ref.invalidate(quarantineListProvider(filter)),
                  child: Text(l10n.commonRetry),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.paddingLarge),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(l10n.syIntro, style: const TextStyle(color: BoColors.muted)),
            OutlinedButton.icon(
              key: const Key('sync-refresh'),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.commonRefresh),
              onPressed: () {
                ref.invalidate(syncOverviewProvider);
                ref.invalidate(quarantineListProvider(filter));
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        overview.when(
          data: (o) => _Health(overview: o),
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => AdminErrorBanner(message: commonAdminError(l10n, e)),
        ),
        const SizedBox(height: 20),
        if (o != null) ...[
          CardTitle(l10n.syTills),
          LayoutBuilder(
            builder: (context, c) {
              final per = c.maxWidth >= 1100
                  ? 4
                  : c.maxWidth >= 700
                  ? 2
                  : 1;
              final w = (c.maxWidth - 12 * (per - 1)) / per;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final t in o.tills)
                    SizedBox(
                      width: w,
                      child: _TillCard(till: t),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
        ],
        LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 1000 && o != null
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: inbox),
                    const SizedBox(width: 20),
                    SizedBox(width: 340, child: _Last24(overview: o)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    inbox,
                    if (o != null) ...[
                      const SizedBox(height: 16),
                      _Last24(overview: o),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    Status filter,
    QuarantineEntry entry,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => _ResolveDialog(
        onSubmit: (note) => ref
            .read(quarantineListProvider(filter).notifier)
            .resolve(entry.recordId, note),
      ),
    );
    if (done == true) {
      ref.invalidate(syncOverviewProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.syncAdminResolved)));
    }
  }
}

/// The one-line answer: all good, a till is behind, or something to review.
class _Health extends StatelessWidget {
  const _Health({required this.overview});

  final SyncOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final o = overview;
    final behind = o.tills.where((t) => t.health != 'ONLINE').length;
    final up = o.tills.length - behind;
    final pending = o.tills.fold(0, (a, t) => a + (t.pending ?? 0));
    final (bg, border, dot, icon, title, sub) = o.open > 0
        ? (
            BoColors.dangerBg,
            BoColors.dangerDot,
            BoColors.danger,
            Icons.error_outline,
            l10n.syReviewTitle(o.open),
            l10n.syReviewSub,
          )
        : behind > 0
        ? (
            BoColors.warningBg,
            BoColors.warningDot,
            BoColors.warningDot,
            Icons.wifi_off,
            l10n.syLateTitle(behind),
            l10n.syLateSub,
          )
        : (
            BoColors.successBg,
            BoColors.successDot,
            BoColors.successDot,
            Icons.check,
            l10n.syAllGood,
            l10n.syAllGoodSub,
          );
    Widget figure(String value, String label, Key key) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          key: key,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        Text(label, style: const TextStyle(fontSize: 12.5)),
      ],
    );
    return Container(
      key: const Key('sync-health'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: dot,
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        key: const Key('sync-health-title'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(sub),
                    ],
                  ),
                ),
              ],
            ),
          ),
          figure(
            l10n.syOfTotal(up, o.tills.length),
            l10n.syTillsUp,
            const Key('sync-up'),
          ),
          figure(
            pending.toString(),
            l10n.syPendingLabel,
            const Key('sync-pending'),
          ),
          figure(o.open.toString(), l10n.syToReview, const Key('sync-open')),
        ],
      ),
    );
  }
}

class _TillCard extends StatelessWidget {
  const _TillCard({required this.till});

  final SyncTill till;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = till;
    final (label, tone) = switch (t.health) {
      'ONLINE' => (l10n.syOnline, 'good'),
      'LATE' => (l10n.syLate, 'flat'),
      'OFFLINE' => (l10n.syOffline, 'bad'),
      _ => (l10n.syNever, 'flat'),
    };
    final warn = t.health == 'OFFLINE' || t.health == 'LATE';
    Widget line(String k, String v, {bool strong = false}) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: const TextStyle(fontSize: 13, color: BoColors.muted),
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: 13,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
              color: strong ? BoColors.warning : BoColors.ink,
            ),
          ),
        ],
      ),
    );
    return Container(
      key: Key('sync-device-${t.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: t.health == 'OFFLINE' ? BoColors.warningDot : BoColors.border,
          width: t.health == 'OFFLINE' ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      t.branchName,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: BoColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Chip2(label, tone),
            ],
          ),
          const SizedBox(height: 6),
          line(l10n.syLastSeen, agoText(context, t.lastSeenAt), strong: warn),
          line(l10n.syLastPush, agoText(context, t.lastPushAt)),
          line(
            l10n.syPending,
            t.pending == null ? l10n.syPendingUnknown : t.pending.toString(),
            strong: (t.pending ?? 0) > 0,
          ),
          if (warn)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                t.health == 'OFFLINE' ? l10n.syOfflineHelp : l10n.syLateHelp,
                style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _Last24 extends StatelessWidget {
  const _Last24({required this.overview});

  final SyncOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String typeName(String t) {
      final n = l10n.syTypeName(t.replaceAll('.', '_'));
      return n == '-' ? t : n;
    }

    return Card2(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(l10n.syLast24),
          for (final t in overview.byType)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      typeName(t.type),
                      style: const TextStyle(color: BoColors.muted),
                    ),
                  ),
                  Text(
                    t.applied.toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (t.quarantined > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Chip2(t.quarantined.toString(), 'bad'),
                    ),
                ],
              ),
            ),
          if (overview.byType.isEmpty)
            Text(l10n.rrNoSales, style: const TextStyle(color: BoColors.muted)),
          if (overview.byHour.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l10n.syByHour,
              style: const TextStyle(fontSize: 12.5, color: BoColors.muted),
            ),
            const SizedBox(height: 6),
            BarChart(
              key: const Key('sync-hours'),
              height: 90,
              bars: [
                for (final h in overview.byHour)
                  Bar(h.hour.hour.toString(), h.count, h.count.toString()),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuarantineCard extends StatefulWidget {
  const _QuarantineCard({
    super.key,
    required this.entry,
    required this.deviceName,
    required this.onResolve,
  });

  final QuarantineEntry entry;
  final String? deviceName;
  final VoidCallback onResolve;

  @override
  State<_QuarantineCard> createState() => _QuarantineCardState();
}

class _QuarantineCardState extends State<_QuarantineCard> {
  bool _technical = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final entry = widget.entry;
    final typeName = l10n.syTypeName(entry.type.replaceAll('.', '_'));
    final fields = readableFields(l10n, entry.payload);
    final resolved = entry.resolvedAt != null;
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: BoColors.divider)),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: resolved ? BoColors.successBg : BoColors.dangerBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              resolved ? Icons.check : Icons.report_gmailerrorred,
              color: resolved ? BoColors.success : BoColors.danger,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.syErrorTitle(entry.errorCode),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  l10n.syRecordOf(
                    typeName == '-' ? entry.type : typeName,
                    widget.deviceName ?? l10n.syncAdminUnknownDevice,
                    formatAdminDateTime(entry.occurredAt),
                  ),
                  style: const TextStyle(fontSize: 13, color: BoColors.body),
                ),
                if (fields.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: BoColors.header,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Wrap(
                      spacing: 20,
                      runSpacing: 4,
                      children: [
                        for (final (k, v) in fields.take(8))
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: l10n.auLabel(k),
                                  style: const TextStyle(color: BoColors.muted),
                                ),
                                TextSpan(text: v),
                              ],
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                      ],
                    ),
                  ),
                if (resolved)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.syncAdminResolvedLine(
                        formatAdminDateTime(entry.resolvedAt!),
                        entry.resolutionNote ?? '',
                      ),
                      key: Key('quarantine-resolution-${entry.recordId}'),
                      style: const TextStyle(color: BoColors.success),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: l10n.auLabel(l10n.sySuggestion),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: l10n.syErrorHint(entry.errorCode)),
                        ],
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!resolved)
                      FilledButton(
                        key: Key('quarantine-resolve-${entry.recordId}'),
                        onPressed: widget.onResolve,
                        child: Text(l10n.syncAdminResolve),
                      ),
                    TextButton(
                      key: Key('quarantine-technical-${entry.recordId}'),
                      onPressed: () => setState(() => _technical = !_technical),
                      child: Text(
                        _technical ? l10n.syHideTechnical : l10n.syTechnical,
                      ),
                    ),
                  ],
                ),
                if (_technical) ...[
                  Text(
                    l10n.syncAdminErrorLine(
                      entry.errorCode,
                      entry.errorMessage,
                    ),
                    key: Key('quarantine-error-${entry.recordId}'),
                    style: const TextStyle(color: BoColors.danger),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: BoColors.hover,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      formatPayload(entry.payload),
                      key: Key('quarantine-payload-${entry.recordId}'),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The record's payload as indented JSON, for reading.
String formatPayload(Object? payload) =>
    const JsonEncoder.withIndent('  ').convert(payload);

class _ResolveDialog extends StatefulWidget {
  const _ResolveDialog({required this.onSubmit});

  final Future<void> Function(String note) onSubmit;

  @override
  State<_ResolveDialog> createState() => _ResolveDialogState();
}

class _ResolveDialogState extends State<_ResolveDialog> {
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final note = _note.text.trim();
    if (note.isEmpty) {
      setState(() => _error = l10n.syncAdminNoteRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(note);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = apiErrorCode(e) == 'CONFLICT'
            ? l10n.syncAdminAlreadyResolved
            : commonAdminError(l10n, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.syncAdminResolveTitle),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) AdminErrorBanner(message: _error!),
            Text(l10n.syncAdminResolveHelp),
            const SizedBox(height: AppDimensions.paddingMedium),
            TextField(
              key: const Key('quarantine-note'),
              controller: _note,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.syncAdminNote),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        ElevatedButton(
          key: const Key('quarantine-note-submit'),
          onPressed: _busy ? null : _submit,
          child: Text(l10n.syncAdminResolve),
        ),
      ],
    );
  }
}
