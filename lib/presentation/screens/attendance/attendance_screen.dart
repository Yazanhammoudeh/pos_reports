import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// intl exports its own TextDirection (RTL/LTR uppercase); hide it so Flutter's
// TextDirection stays visible if used later in this file.
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_theme.dart';
import '../../../data/dto/attendance_dto.dart';
import '../../providers/app_providers.dart';

/// List report for user attendance: period filters + horizontal-scroll table.
class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  static final _date = DateFormat('yyyy-MM-dd');
  static final _displayDate = DateFormat('dd/MM/yyyy, HH:mm');

  String _formatDateTime(String raw) {
    if (raw.trim().isEmpty) return '—';
    try {
      return _displayDate.format(
        DateFormat('yyyy-MM-dd HH:mm:ss').parseLoose(raw),
      );
    } catch (_) {
      return raw;
    }
  }

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    bool isFrom,
  ) async {
    final current = isFrom
        ? ref.read(attendanceFromDateProvider)
        : ref.read(attendanceToDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('ar'),
    );
    if (picked == null) return;
    if (isFrom) {
      ref.read(attendanceFromDateProvider.notifier).state = picked;
    } else {
      ref.read(attendanceToDateProvider.notifier).state = picked;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final from = ref.watch(attendanceFromDateProvider);
    final to = ref.watch(attendanceToDateProvider);
    final attendance = ref.watch(attendanceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير الحضور'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(attendanceProvider),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFilterBar(context, ref, from, to),
              const SizedBox(height: 16),
              attendance.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => _buildError(context, ref, error),
                data: (rows) => _buildTable(context, ref, rows),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(
    BuildContext context,
    WidgetRef ref,
    DateTime from,
    DateTime to,
  ) {
    final now = DateTime.now();
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    final showingToday = sameDay(from, now) && sameDay(to, now);
    final weekStart =
        DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
    final showingWeek = sameDay(from, weekStart) && sameDay(to, now);
    final monthStart = DateTime(now.year, now.month, 1);
    final showingMonth = sameDay(from, monthStart) && sameDay(to, now);

    void setRange(DateTime start) {
      ref.read(attendanceFromDateProvider.notifier).state = start;
      ref.read(attendanceToDateProvider.notifier).state = DateTime.now();
      // attendanceProvider watches both dates and refetches automatically.
    }

    Widget quickButton({
      required IconData icon,
      required String label,
      required bool active,
      required VoidCallback onPressed,
    }) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: active ? GctColors.blue : null,
          side: BorderSide(color: active ? GctColors.blue : GctColors.line),
          backgroundColor: active ? GctColors.blue.withOpacity(0.10) : null,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          textStyle: const TextStyle(fontSize: 12),
        ),
      );
    }

    final users = ref.watch(posUsersProvider);
    final selectedUserId = ref.watch(attendanceUserIdProvider) ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GctColors.line),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.rtl,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickDate(context, ref, true),
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(_date.format(from)),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('إلى', style: TextStyle(color: GctColors.muted)),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickDate(context, ref, false),
                icon: const Icon(Icons.event, size: 18),
                label: Text(_date.format(to)),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              quickButton(
                icon: Icons.today,
                label: 'اليوم',
                active: showingToday,
                onPressed: () => setRange(DateTime.now()),
              ),
              quickButton(
                icon: Icons.view_week,
                label: 'آخر أسبوع',
                active: showingWeek,
                onPressed: () => setRange(
                  DateTime(now.year, now.month, now.day)
                      .subtract(const Duration(days: 6)),
                ),
              ),
              quickButton(
                icon: Icons.calendar_month,
                label: 'آخر شهر',
                active: showingMonth,
                onPressed: () => setRange(monthStart),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<int>(
                value: selectedUserId,
                isDense: true,
                dropdownColor: Theme.of(context).cardColor,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : GctColors.ink,
                ),
                items: [
                  const DropdownMenuItem<int>(
                    value: 0,
                    child: Text('كل المستخدمين'),
                  ),
                  ...?users.whenData(
                    (list) {
                      final seen = <int>{};
                      return list
                          .where((u) => u.id > 0 && seen.add(u.id))
                          .map(
                            (u) => DropdownMenuItem<int>(
                              value: u.id,
                              child: Text(u.displayName),
                            ),
                          )
                          .toList();
                    },
                  ).value,
                ],
                onChanged: (value) => ref
                    .read(attendanceUserIdProvider.notifier)
                    .state = (value == null || value == 0) ? null : value,
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => ref.invalidate(attendanceProvider),
                icon: const Icon(Icons.search),
                label: const Text('عرض التقرير'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Opens the per-row details dialog for an attendance record.
  /// Step 2.1: fetches the PDF bytes via attendancePdfProvider(id) with
  /// loading/error states. The embedded PDF viewer comes in the next step.
  Future<void> _openDetailsDialog(
    BuildContext context,
    WidgetRef ref,
    int id,
  ) {
    return showDialog<void>(
      context: context,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final pdfAsync = ref.watch(attendancePdfProvider(id));
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('تفاصيل الحضور'),
              content: SizedBox(
                width: 320,
                child: pdfAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        describeFailure(error),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GctColors.red),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.invalidate(attendancePdfProvider(id)),
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                  data: (pdf) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.picture_as_pdf,
                          size: 44, color: GctColors.red),
                      const SizedBox(height: 8),
                      Text(
                        pdf.fileName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text('${pdf.bytes.length} bytes'),
                      const SizedBox(height: 12),
                      const Text(
                        'عارض PDF سيُضاف في الخطوة القادمة',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: GctColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إغلاق'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFEECEC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GctColors.red),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: GctColors.red, size: 36),
          const SizedBox(height: 8),
          Text(
            describeFailure(error),
            textAlign: TextAlign.center,
            style: const TextStyle(color: GctColors.red),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => ref.invalidate(attendanceProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    WidgetRef ref,
    List<AttendanceRecord> rows,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? const Color(0xFF1E293B) : GctColors.line;

    if (rows.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          children: [
            Icon(Icons.event_busy,
                size: 44, color: isDark ? Colors.white54 : GctColors.muted),
            const SizedBox(height: 12),
            Text(
              'لا توجد بيانات حضور للفترة المحددة',
              style: TextStyle(
                color: isDark ? Colors.white70 : GctColors.muted,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            isDark ? const Color(0xFF2F5597) : const Color(0xFF3F6CB5),
          ),
          headingTextStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
          dataTextStyle: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white70 : GctColors.ink,
          ),
          columnSpacing: 24,
          horizontalMargin: 16,
          columns: const [
            DataColumn(label: Text('رقم الموظف')),
            DataColumn(label: Text('اسم الموظف')),
            DataColumn(label: Text('وقت الحضور')),
            DataColumn(label: Text('وقت الانصراف')),
            DataColumn(label: Text('رقم الشفت')),
            DataColumn(label: Text('التفاصيل')),
          ],
          rows: rows.asMap().entries
              .map(
                (entry) {
                  final i = entry.key;
                  final r = entry.value;
                  // Alternating rows, exactly like the reference image.
                  final rowColor = isDark
                      ? (i.isEven
                          ? const Color(0xFF101827)
                          : const Color(0xFF16233A))
                      : (i.isEven
                          ? Colors.white
                          : const Color(0xFFEAF1FA));
                  return DataRow(
                    color: WidgetStateProperty.all(rowColor),
                    cells: [
                      DataCell(Text('${r.userId}')),
                      DataCell(Text(r.employeeName)),
                      DataCell(Text(_formatDateTime(r.clockInTime))),
                      DataCell(Text(r.clockedOut
                          ? _formatDateTime(r.clockOutTime)
                          : '—')),
                      DataCell(Text('${r.shiftNo}')),
                      DataCell(
                        IconButton(
                          icon: const Icon(Icons.visibility_outlined,
                              size: 20, color: GctColors.blue),
                          tooltip: 'عرض التفاصيل',
                          onPressed: () =>
                              _openDetailsDialog(context, ref, r.id),
                        ),
                      ),
                    ],
                  );
                },
              )
              .toList(),
        ),
      ),
    );
  }
}
