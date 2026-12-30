/// Shared in-memory store for edited staff attendance statuses.
/// Key: vendorCode -> (date ymd -> status: Present/CL/Leave)
class StaffAttendanceEditStore {
  static final Map<String, Map<String, String>> _edits = {};

  static Map<String, String> editsFor(String vendorCode) =>
      _edits.putIfAbsent(vendorCode, () => {});

  static void set(String vendorCode, String ymd, String status) {
    editsFor(vendorCode)[ymd] = status;
  }

  static String? get(String vendorCode, String ymd) =>
      _edits[vendorCode]?[ymd];
}
