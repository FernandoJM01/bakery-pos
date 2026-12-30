import 'dart:convert';

import 'package:bakery_pos/core/money/money.dart';
import 'package:bakery_pos/l10n/app_localizations.dart';

/// A record's data as label and value pairs a person can read (M29): ids
/// left out, amounts in pesos, known codes in Spanish. Unknown fields keep
/// their own name.
List<(String, String)> readableFields(AppLocalizations l10n, Object? data) {
  if (data is! Map) return const [];
  final out = <(String, String)>[];
  for (final MapEntry(:key, :value) in data.entries) {
    final k = key.toString();
    if (value == null || _isId(k)) continue;
    final label = l10n.auField(k);
    final text = _value(l10n, k, value);
    if (text.isEmpty) continue;
    out.add((label == '-' ? k : label, text));
  }
  return out;
}

/// The headline amount of a record, if it has one.
int? mainAmountCents(Object? data) {
  if (data is! Map) return null;
  for (final k in const [
    'totalCents',
    'amountCents',
    'varianceCents',
    'floatCents',
    'feeCents',
  ]) {
    final v = data[k];
    if (v is int) return v;
  }
  return null;
}

bool _isId(String k) =>
    k == 'id' || k.endsWith('Id') || k.endsWith('Ids') || k == 'sessionId';

String _value(AppLocalizations l10n, String key, Object value) {
  if (value is num && key.endsWith('Cents')) {
    return formatCents(value.round());
  }
  if (value is bool) return l10n.auValue(value.toString());
  if (value is String) {
    final known = l10n.auValue(value);
    final s = known == '-' ? value : known;
    return s.length > 160 ? '${s.substring(0, 160)}…' : s;
  }
  if (value is num) return value.toString();
  if (value is List) {
    if (value.isEmpty) return '';
    if (value.every((e) => e is String || e is num)) return value.join(', ');
    return value.length.toString();
  }
  if (value is Map) {
    final amount = mainAmountCents(value);
    if (amount != null) return formatCents(amount);
  }
  final s = jsonEncode(value);
  return s.length > 160 ? '${s.substring(0, 160)}…' : s;
}
