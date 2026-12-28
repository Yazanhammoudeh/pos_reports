import '../dto/attendance_dto.dart';
import '../dto/attendance_pdf_dto.dart';
import '../dto/pos_report_dto.dart';
import '../dto/sales_item_dto.dart';
import '../dto/user_dto.dart';
import 'api_client.dart';

/// Typed access to the POS endpoints used by the reports app.
class PosApi {
  PosApi(this._client);

  final ApiClient _client;

  /// `GET /api/users` — same endpoint the waiter system uses for PIN login.
  Future<List<PosUser>> fetchUsers() async {
    final rows = await _client.getList('/api/users');
    return rows.map(PosUser.fromJson).toList(growable: false);
  }

  Future<SalesReport> fetchPosSales(String from, String to) async {
    final j = await _client.getData(
      '/api/getPosSales?fromDate=$from&toDate=$to',
    );
    return SalesReport.fromJson(j);
  }

  Future<ReceiptsReport> fetchPosReceipts(String from, String to) async {
    final j = await _client.getData(
      '/api/getPosReceipts?fromDate=$from&toDate=$to',
    );
    return ReceiptsReport.fromJson(j);
  }

  Future<ExpensesReport> fetchPosExpenses(String from, String to) async {
    final j = await _client.getData(
      '/api/getPosExpenses?fromDate=$from&toDate=$to',
    );
    return ExpensesReport.fromJson(j);
  }

  /// `GET /api/getPosSalesItems` — sales items breakdown for a date range.
  Future<List<SalesItemRecord>> fetchPosSalesItems(String from, String to) async {
    final rows = await _client.getList(
      '/api/getPosSalesItems?fromDate=$from&toDate=$to',
    );
    return rows.map(SalesItemRecord.fromJson).toList(growable: false);
  }

  /// `GET /api/getAttendanceHistoryPdf?id=<record id>` — PDF as base64.
  Future<AttendancePdf> fetchAttendanceHistoryPdf(int id) async {
    final j = await _client.getData('/api/getAttendanceHistoryPdf?id=$id');
    return AttendancePdf.fromJson(j);
  }

  /// `GET /api/getAttendanceHistory` — `userId` is optional on the server.
  Future<List<AttendanceRecord>> fetchAttendanceHistory(
    String from,
    String to, {
    int? userId,
  }) async {
    final query = userId == null
        ? 'fromDate=$from&toDate=$to'
        : 'fromDate=$from&toDate=$to&userId=$userId';
    final rows =
        await _client.getList('/api/getAttendanceHistory?$query');
    return rows.map(AttendanceRecord.fromJson).toList(growable: false);
  }
}
