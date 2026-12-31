import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// intl exports its own TextDirection (RTL/LTR uppercase); hide it so Flutter's
// TextDirection.rtl used by the RTL layout stays visible here.
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_theme.dart';
import '../../../data/dto/pos_report_dto.dart';
import '../attendance/attendance_screen.dart';
import '../sales_items/sales_items_screen.dart';
import '../../widgets/kpi_card.dart';
import '../../providers/app_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.onSignOut});

  final VoidCallback onSignOut;

  static final _money = NumberFormat.currency(
    symbol: '₪',
    decimalDigits: 2,
    locale: 'en_US',
  );
  static final _date = DateFormat('yyyy-MM-dd');

  String _moneyText(double v) => _money.format(v);
  String _percentText(double v) => '${v.toStringAsFixed(0)}%';

  Future<void> _pickDate(
    BuildContext context,
    WidgetRef ref,
    bool isFrom,
  ) async {
    final current = isFrom
        ? ref.read(fromDateProvider)
        : ref.read(toDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('ar'),
    );
    if (picked == null) return;
    if (isFrom) {
      ref.read(fromDateProvider.notifier).state = picked;
    } else {
      ref.read(toDateProvider.notifier).state = picked;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user;
    final from = ref.watch(fromDateProvider);
    final to = ref.watch(toDateProvider);
    final reports = ref.watch(reportsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تقارير نقطة البيع'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                user?.displayName ?? '',
                style: const TextStyle(fontSize: 12, color: GctColors.muted),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
            onPressed: () => ref.invalidate(reportsProvider),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'خروج',
            onPressed: onSignOut,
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
              const SizedBox(height: 12),
              _buildReportButtons(context),
              const SizedBox(height: 16),
              reports.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => _buildError(context, ref, error),
                data: (data) => _buildGrid(data),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: GctColors.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.receipt_long),
            label: const Text('تقرير المبيعات'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SalesItemsScreen()),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: GctColors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.people_alt_outlined),
            label: const Text('تقرير الحضور'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AttendanceScreen()),
            ),
          ),
        ),
      ],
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
    final monthStart =
        DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29));
    final showingMonth = sameDay(from, monthStart) && sameDay(to, now);

    void showToday() {
      final today = DateTime.now();
      ref.read(fromDateProvider.notifier).state = today;
      ref.read(toDateProvider.notifier).state = today;
      // reportsProvider watches both dates, so it refetches automatically.
    }

    void showLastWeek() {
      final today = DateTime.now();
      ref.read(fromDateProvider.notifier).state =
          DateTime(today.year, today.month, today.day)
              .subtract(const Duration(days: 6));
      ref.read(toDateProvider.notifier).state = today;
    }

    void showLastMonth() {
      final today = DateTime.now();
      ref.read(fromDateProvider.notifier).state =
          DateTime(today.year, today.month, today.day)
              .subtract(const Duration(days: 29));
      ref.read(toDateProvider.notifier).state = today;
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
                onPressed: showToday,
              ),
              quickButton(
                icon: Icons.view_week,
                label: 'آخر أسبوع',
                active: showingWeek,
                onPressed: showLastWeek,
              ),
              quickButton(
                icon: Icons.calendar_month,
                label: 'آخر شهر',
                active: showingMonth,
                onPressed: showLastMonth,
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: () => ref.invalidate(reportsProvider),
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
            onPressed: () => ref.invalidate(reportsProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(ReportBundle d) {
    final s = d.sales;
    final r = d.receipts;
    final e = d.expenses;

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 1100
            ? 3
            : constraints.maxWidth >= 700
                ? 2
                : 1;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          // 2.2 gives cards enough height on narrow phones when titles wrap.
          childAspectRatio: 2.2,
          children: [
            KpiCard(
              title: 'إجمالي المبيعات',
              value: _moneyText(s.totalSales),
              percent: _percentText(s.totalSalesPercent),
              icon: Icons.shopping_cart,
              tone: GctColors.blue,
            ),
            KpiCard(
              title: 'إجمالي مرتجع المبيعات',
              value: _moneyText(s.totalReturnSales),
              percent: _percentText(s.totalReturnSalesPercent),
              icon: Icons.assignment_return,
              tone: GctColors.orange,
            ),
            KpiCard(
              title: 'إجمالي الخصم',
              value: _moneyText(s.totalDiscount),
              icon: Icons.discount,
              tone: GctColors.red,
            ),
            KpiCard(
              title: 'صافي المبيعات',
              value: _moneyText(s.netSales),
              percent: _percentText(s.netSalesPercent),
              icon: Icons.trending_up,
              tone: GctColors.green,
            ),
            KpiCard(
              title: 'المقبوضات',
              value: _moneyText(r.totalReceipts),
              percent: _percentText(r.totalReceiptsPercent),
              icon: Icons.account_balance_wallet,
              tone: GctColors.blue,
            ),
            KpiCard(
              title: 'المصاريف',
              value: _moneyText(e.totalExpenses),
              percent: _percentText(e.totalExpensesPercent),
              icon: Icons.receipt_long,
              tone: GctColors.orange,
            ),
          ],
        );
      },
    );
  }
}
