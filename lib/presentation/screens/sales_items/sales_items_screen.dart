import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// intl exports its own TextDirection (RTL/LTR uppercase); hide it so Flutter's
// TextDirection.rtl used by the RTL layout stays visible here.
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_theme.dart';
import '../../../data/dto/sales_item_dto.dart';
import '../../providers/app_providers.dart';

/// Sales items breakdown report: date filters + horizontal-scroll table.
class SalesItemsScreen extends ConsumerWidget {
  const SalesItemsScreen({super.key});

  static final _date = DateFormat('yyyy-MM-dd');
  static final _qty = NumberFormat('0.0');
  static final _money = NumberFormat('0.00');

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    bool isFrom,
  ) async {
    final current = isFrom
        ? ref.read(salesItemsFromDateProvider)
        : ref.read(salesItemsToDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('ar'),
    );
    if (picked == null) return;
    if (isFrom) {
      ref.read(salesItemsFromDateProvider.notifier).state = picked;
    } else {
      ref.read(salesItemsToDateProvider.notifier).state = picked;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final from = ref.watch(salesItemsFromDateProvider);
    final to = ref.watch(salesItemsToDateProvider);
    final items = ref.watch(salesItemsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير أصناف المبيعات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(salesItemsProvider),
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
              items.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => _buildError(context, ref, error),
                data: (rows) => _buildTable(context, rows),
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
      ref.read(salesItemsFromDateProvider.notifier).state = start;
      ref.read(salesItemsToDateProvider.notifier).state = DateTime.now();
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
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pickDate(context, ref, true),
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(_date.format(from)),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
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
          FilledButton.icon(
            onPressed: () => ref.invalidate(salesItemsProvider),
            icon: const Icon(Icons.search),
            label: const Text('عرض التقرير'),
          ),
        ],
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
            onPressed: () => ref.invalidate(salesItemsProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(BuildContext context, List<SalesItemRecord> rows) {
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
              'لا توجد مبيعات للفترة المحددة',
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
            DataColumn(label: Text('الرقم')),
            DataColumn(label: Text('المجموعة')),
            DataColumn(label: Text('الصنف')),
            DataColumn(label: Text('الكمية')),
            DataColumn(label: Text('السعر')),
            DataColumn(label: Text('المجموع')),
            DataColumn(label: Text('الخصم')),
            DataColumn(label: Text('المجموع الكلي')),
          ],
          rows: rows.asMap().entries
              .map(
                (entry) {
                  final i = entry.key;
                  final r = entry.value;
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
                      DataCell(Text(r.itemId)),
                      DataCell(Text(r.category)),
                      DataCell(Text(r.itemName)),
                      DataCell(Text(_qty.format(r.quantity))),
                      DataCell(Text(_money.format(r.price))),
                      DataCell(Text(_money.format(r.total))),
                      DataCell(Text(_money.format(r.discount))),
                      DataCell(Text(_money.format(r.grandTotal))),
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
