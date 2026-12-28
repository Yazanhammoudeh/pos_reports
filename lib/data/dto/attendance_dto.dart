/// One row of `/api/getAttendanceHistory`.
///
/// The POS sends clock times as strings like "2026-01-08 12:52:01".
/// `shiftId` is exposed as `shiftNo` to match the report's column label.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.employeeName,
    required this.clockInTime,
    required this.clockOutTime,
    required this.clockedOut,
    required this.shiftNo,
    required this.terminalId,
  });

  final int id;
  final int userId;
  final String employeeName;
  final String clockInTime;
  final String clockOutTime;
  final bool clockedOut;
  final int shiftNo;
  final int terminalId;

  factory AttendanceRecord.fromJson(Map<String, Object?> j) => AttendanceRecord(
        id: _int(j['id']) ?? 0,
        userId: _int(j['userId']) ?? 0,
        employeeName: (j['employeeName'] ?? '').toString(),
        clockInTime: (j['clockInTime'] ?? '').toString(),
        clockOutTime: (j['clockOutTime'] ?? '').toString(),
        clockedOut: j['clockedOut'] == 1 || j['clockedOut'] == true,
        shiftNo: _int(j['shiftId'] ?? j['shiftNo']) ?? 0,
        terminalId: _int(j['terminalId']) ?? 0,
      );

  static int? _int(Object? v) =>
      v is int ? v : int.tryParse(v?.toString() ?? '');
}
