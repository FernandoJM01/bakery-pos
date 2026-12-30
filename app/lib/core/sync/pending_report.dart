/// How many records the tablet still has to send, as the sync worker last
/// counted. Device requests carry it in the X-Pending-Records header so the
/// back office can show it per till (M29). Null until the first count.
class PendingReport {
  PendingReport._();

  static int? count;
}
