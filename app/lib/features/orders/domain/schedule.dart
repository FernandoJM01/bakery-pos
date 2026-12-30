import '../../../core/api/generated/models/customer_order.dart';
import '../../../core/api/generated/models/order_kind.dart';
import '../../../core/api/generated/models/order_status.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// YYYY-MM-DD of a calendar day.
String isoDay(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// Whether a standing order is due on [day], skips and pauses included;
/// the same rule as the server's `isDue` (M6 brief 4.1).
bool orderDueOn(CustomerOrder o, DateTime day, {bool countSkips = true}) {
  final d = isoDay(day);
  if (o.status == OrderStatus.ended) return false;
  if (d.compareTo(o.startDate) < 0) return false;
  if (o.kind == OrderKind.oneOff) {
    if (d != o.startDate) return false;
  } else {
    if (o.endDate != null && d.compareTo(o.endDate!) > 0) return false;
    if (o.weekdays & (1 << (day.weekday - 1)) == 0) return false;
  }
  if (countSkips && o.skips.contains(d)) return false;
  final from = o.pausedFrom;
  if (from != null &&
      d.compareTo(from) >= 0 &&
      (o.pausedUntil == null || d.compareTo(o.pausedUntil!) <= 0)) {
    return false;
  }
  return true;
}
