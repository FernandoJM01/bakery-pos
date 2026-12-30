import 'package:bakery_pos/features/backoffice/common/date_range_popover.dart';

import 'dart:typed_data';

import 'package:bakery_pos/core/api/api_client_provider.dart';
import 'package:bakery_pos/core/download/save_file.dart';
import 'package:bakery_pos/core/theme/app_dimensions.dart';
import 'package:bakery_pos/features/backoffice/common/admin_ui.dart';
import 'package:bakery_pos/features/branches/data/branches_service.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:bakery_pos/features/backoffice/common/admin_responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'production_tab.dart';
import 'report_tabs.dart';
import 'pulse_tab.dart';

String _day(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _mime = {
  'csv': 'text/csv',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'pdf': 'application/pdf',
};

/// Downloads a report file (M9.4) as bytes: the generated client would read
/// it as text and break an Excel file.
Future<void> exportReport(
  BuildContext context,
  WidgetRef ref,
  String path,
  Map<String, String> query,
  String format,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final res = await ref
        .read(dioProvider)
        .get<List<int>>(
          '/v1/reports/$path/export',
          queryParameters: {...query, 'format': format},
          options: Options(responseType: ResponseType.bytes),
        );
    final name =
        RegExp(r'filename="([^"]+)"')
            .firstMatch(res.headers.value('content-disposition') ?? '')
            ?.group(1) ??
        'reporte.$format';
    await saveFile(name, Uint8List.fromList(res.data!), _mime[format]!);
    messenger.showSnackBar(SnackBar(content: Text(l10n.reportsExported(name))));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(commonAdminError(l10n, e))));
  }
}

/// Back office Reportes (M9): the owner's dashboard, sales grouped any way,
/// stock and balances, each one exported for the accountant.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _branchId;
  late DateTimeRange _range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 6)),
    end: DateTime.now(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final branches = ref.watch(branchesServiceProvider).value ?? const [];
    final phone = isAdminPhone(context);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          // On a phone the section's name is already in the top bar.
          title: phone ? null : Text(l10n.navReports),
          toolbarHeight: phone ? 0 : null,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(key: const Key('tab-pulse'), text: l10n.rpTabPulse),
              Tab(key: const Key('tab-dashboard'), text: l10n.reportsDashboard),
              Tab(key: const Key('tab-sales'), text: l10n.reportsSales),
              Tab(key: const Key('tab-production'), text: l10n.rpTabProduction),
              Tab(
                key: const Key('tab-collections'),
                text: l10n.rpTabCollections,
              ),
            ],
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: phone
                  ? const EdgeInsets.fromLTRB(16, 12, 16, 4)
                  : const EdgeInsets.all(AppDimensions.paddingMedium),
              child: Wrap(
                spacing: AppDimensions.paddingMedium,
                runSpacing: AppDimensions.paddingSmall,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  BoDateRangeButton(
                    key: const Key('reports-range'),
                    label: l10n.reportsRange(
                      _day(_range.start),
                      _day(_range.end),
                    ),
                    range: _range,
                    firstDate: DateTime(DateTime.now().year - 2),
                    lastDate: DateTime.now(),
                    onPicked: (r) => setState(() => _range = r),
                  ),
                  SizedBox(
                    width: phone ? double.infinity : 240,
                    child: DropdownButtonFormField<String?>(
                      key: const Key('reports-branch'),
                      isExpanded: true,
                      initialValue: _branchId,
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
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  PulseTab(
                    key: ValueKey('p$_branchId${_range.end}'),
                    branchId: _branchId,
                    date: _day(_range.end),
                  ),
                  PeriodSummaryTab(
                    key: ValueKey('d$_branchId$_range'),
                    branchId: _branchId,
                    from: _day(_range.start),
                    to: _day(_range.end),
                  ),
                  SalesTab(
                    key: ValueKey('s$_branchId$_range'),
                    branchId: _branchId,
                    from: _day(_range.start),
                    to: _day(_range.end),
                    exportButtons: (q) =>
                        _exportButtons(context, ref, 'sales', q),
                  ),
                  ProductionTab(
                    key: ValueKey('v$_branchId${_range.end}'),
                    branchId: _branchId,
                    date: _day(_range.end),
                  ),
                  CollectionsTab(
                    key: ValueKey('b$_branchId$_range'),
                    branchId: _branchId,
                    from: _day(_range.start),
                    to: _day(_range.end),
                    exportButtons: _exportButtons(context, ref, 'orders', {
                      'from': _day(_range.start),
                      'to': _day(_range.end),
                      'branchId': ?_branchId,
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _exportButtons(
  BuildContext context,
  WidgetRef ref,
  String path,
  Map<String, String> query,
) {
  final l10n = AppLocalizations.of(context)!;
  return Wrap(
    spacing: AppDimensions.paddingSmall,
    children: [
      OutlinedButton.icon(
        key: Key('export-$path-xlsx'),
        icon: const Icon(Icons.table_view_outlined),
        label: Text(l10n.reportsExportExcel),
        onPressed: () => exportReport(context, ref, path, query, 'xlsx'),
      ),
      OutlinedButton.icon(
        key: Key('export-$path-csv'),
        icon: const Icon(Icons.description_outlined),
        label: Text(l10n.reportsExportCsv),
        onPressed: () => exportReport(context, ref, path, query, 'csv'),
      ),
      OutlinedButton.icon(
        key: Key('export-$path-pdf'),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: Text(l10n.reportsExportPdf),
        onPressed: () => exportReport(context, ref, path, query, 'pdf'),
      ),
    ],
  );
}
