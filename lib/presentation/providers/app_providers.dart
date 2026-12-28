import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/api/api_client.dart';
import '../../data/api/api_exception.dart';
import '../../data/api/pos_api.dart';
import '../../data/api/pos_server_config.dart';
import '../../data/dto/attendance_dto.dart';
import '../../data/dto/attendance_pdf_dto.dart';
import '../../data/dto/pos_report_dto.dart';
import '../../data/dto/sales_item_dto.dart';
import '../../data/dto/user_dto.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/config_repository.dart';
import '../../services/session_service.dart';
import '../../services/token_storage.dart';

final sharedPrefsProvider = FutureProvider<SharedPreferences>(
  (ref) => SharedPreferences.getInstance(),
);

final configRepositoryProvider = FutureProvider<ConfigRepository>((ref) async {
  return ConfigRepository(await ref.watch(sharedPrefsProvider.future));
});

/// The address chosen by the user. Null until loaded / configured.
final serverConfigProvider = StateProvider<PosServerConfig?>((ref) => null);

final apiClientProvider = Provider<ApiClient>((ref) {
  final config =
      ref.watch(serverConfigProvider) ?? PosServerConfig.initialSuggestion;
  final client = ApiClient(config: config);
  ref.onDispose(client.close);
  return client;
});

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Loads the saved token into the HTTP client once at startup.
final tokenReadyProvider = FutureProvider<void>((ref) async {
  final token = await ref.watch(tokenStorageProvider).read();
  ref.read(apiClientProvider).setToken(token);
});

final posApiProvider = Provider<PosApi>(
  (ref) => PosApi(ref.watch(apiClientProvider)),
);

/// Users list for the optional userId filter on the attendance report.
final posUsersProvider = FutureProvider<List<PosUser>>(
  (ref) => ref.watch(posApiProvider).fetchUsers(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(posApiProvider)),
);

final sessionProvider = ChangeNotifierProvider<SessionService>(
  (ref) => SessionService(),
);

// ---------------------------------------------------------------------------
// Reports
// ---------------------------------------------------------------------------

final fromDateProvider = StateProvider<DateTime>(
  (ref) => DateTime.now().subtract(const Duration(days: 13)),
);
final toDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

final reportsProvider = FutureProvider<ReportBundle>((ref) async {
  final api = ref.watch(posApiProvider);
  final fmt = DateFormat('yyyy-MM-dd');
  final from = fmt.format(ref.watch(fromDateProvider));
  final to = fmt.format(ref.watch(toDateProvider));
  return ReportBundle(
    sales: await api.fetchPosSales(from, to),
    receipts: await api.fetchPosReceipts(from, to),
    expenses: await api.fetchPosExpenses(from, to),
  );
});

// ---------------------------------------------------------------------------
// Attendance history (new feature, step 1: data layer only)
// ---------------------------------------------------------------------------

/// Default period is the current month, as requested in the spec.
final attendanceFromDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});
final attendanceToDateProvider = StateProvider<DateTime>((ref) => DateTime.now());
/// Null means "all users" — the server treats userId as optional.
final attendanceUserIdProvider = StateProvider<int?>((ref) => null);

final attendanceProvider = FutureProvider<List<AttendanceRecord>>((ref) async {
  final api = ref.watch(posApiProvider);
  final fmt = DateFormat('yyyy-MM-dd');
  final from = fmt.format(ref.watch(attendanceFromDateProvider));
  final to = fmt.format(ref.watch(attendanceToDateProvider));
  final userId = ref.watch(attendanceUserIdProvider);
  return api.fetchAttendanceHistory(from, to, userId: userId);
});

/// PDF details for a single attendance record id.
final attendancePdfProvider =
    FutureProvider.family<AttendancePdf, int>((ref, id) async {
  return ref.watch(posApiProvider).fetchAttendanceHistoryPdf(id);
});

// ---------------------------------------------------------------------------
// Sales items report (new feature, step 1: data layer only)
// ---------------------------------------------------------------------------

/// Default period is the current month, matching the spec example.
final salesItemsFromDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});
final salesItemsToDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

final salesItemsProvider = FutureProvider<List<SalesItemRecord>>((ref) async {
  final api = ref.watch(posApiProvider);
  final fmt = DateFormat('yyyy-MM-dd');
  final from = fmt.format(ref.watch(salesItemsFromDateProvider));
  final to = fmt.format(ref.watch(salesItemsToDateProvider));
  return api.fetchPosSalesItems(from, to);
});

String describeFailure(Object error) {
  if (error is ApiException) {
    switch (error.kind) {
      case ApiFailureKind.unreachable:
        return 'Cannot reach the POS server. Check the address and port.';
      case ApiFailureKind.malformedResponse:
        return 'Unexpected response — check the server address and port.';
      case ApiFailureKind.serverError:
        return error.message;
      case ApiFailureKind.notFound:
        return 'Endpoint not found on the server.';
    }
  }
  return error.toString();
}
