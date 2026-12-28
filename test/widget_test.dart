import 'package:flutter_test/flutter_test.dart';

import 'package:gct_reports/app.dart';

void main() {
  testWidgets('App renders the reports dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const GctReportsApp());
    expect(find.text('تقارير نقطة البيع'), findsOneWidget);
  });
}
