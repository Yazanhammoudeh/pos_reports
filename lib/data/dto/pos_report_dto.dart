double _num(Object? v) => v is num
    ? v.toDouble()
    : double.tryParse(v?.toString() ?? '') ?? 0.0;

class SalesReport {
  const SalesReport({
    required this.totalSales,
    required this.totalSalesPercent,
    required this.totalReturnSales,
    required this.totalReturnSalesPercent,
    required this.totalDiscount,
    required this.netSales,
    required this.netSalesPercent,
  });

  final double totalSales;
  final double totalSalesPercent;
  final double totalReturnSales;
  final double totalReturnSalesPercent;
  final double totalDiscount;
  final double netSales;
  final double netSalesPercent;

  factory SalesReport.fromJson(Map<String, Object?> j) => SalesReport(
        totalSales: _num(j['totalSales']),
        totalSalesPercent: _num(j['totalSalesPercent']),
        totalReturnSales: _num(j['totalReturnSales']),
        totalReturnSalesPercent: _num(j['totalReturnSalesPercent']),
        totalDiscount: _num(j['totalDiscount']),
        netSales: _num(j['netSales']),
        netSalesPercent: _num(j['netSalesPercent']),
      );
}

class ReceiptsReport {
  const ReceiptsReport({
    required this.fromDate,
    required this.toDate,
    required this.totalReceipts,
    required this.totalReceiptsPercent,
  });

  final String fromDate;
  final String toDate;
  final double totalReceipts;
  final double totalReceiptsPercent;

  factory ReceiptsReport.fromJson(Map<String, Object?> j) => ReceiptsReport(
        fromDate: j['fromDate']?.toString() ?? '',
        toDate: j['toDate']?.toString() ?? '',
        totalReceipts: _num(j['totalReceipts']),
        totalReceiptsPercent: _num(j['totalReceiptsPercent']),
      );
}

class ExpensesReport {
  const ExpensesReport({
    required this.fromDate,
    required this.toDate,
    required this.totalExpenses,
    required this.totalExpensesPercent,
  });

  final String fromDate;
  final String toDate;
  final double totalExpenses;
  final double totalExpensesPercent;

  factory ExpensesReport.fromJson(Map<String, Object?> j) => ExpensesReport(
        fromDate: j['fromDate']?.toString() ?? '',
        toDate: j['toDate']?.toString() ?? '',
        totalExpenses: _num(j['totalExpenses']),
        totalExpensesPercent: _num(j['totalExpensesPercent']),
      );
}

class ReportBundle {
  const ReportBundle({
    required this.sales,
    required this.receipts,
    required this.expenses,
  });

  final SalesReport sales;
  final ReceiptsReport receipts;
  final ExpensesReport expenses;
}
