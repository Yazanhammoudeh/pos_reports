/// One row of `/api/getPosSalesItems`.
///
/// Sample payload:
/// {"itemId":"1","itemName":"Sama Cola","category":"cola",
///  "quantity":90.0,"price":3.0,"discount":0.0,"total":270.0}
class SalesItemRecord {
  const SalesItemRecord({
    required this.itemId,
    required this.itemName,
    required this.category,
    required this.quantity,
    required this.price,
    required this.discount,
    required this.total,
  });

  final String itemId;
  final String itemName;
  final String category;
  final double quantity;
  final double price;
  final double discount;
  final double total;

  /// "المجموع الكلي" in the reference table — total after discount.
  /// The endpoint does not return this column explicitly.
  double get grandTotal => total - discount;

  factory SalesItemRecord.fromJson(Map<String, Object?> j) => SalesItemRecord(
        itemId: j['itemId']?.toString() ?? '',
        itemName: (j['itemName'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        quantity: _num(j['quantity']),
        price: _num(j['price']),
        discount: _num(j['discount']),
        total: _num(j['total']),
      );

  static double _num(Object? v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;
}
