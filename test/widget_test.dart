// test/widget_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:bid_atlas/main.dart';

void main() {
  testWidgets('BidAtlas app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BidAtlasApp());
    expect(find.text('Bid Atlas'), findsOneWidget);
  });
}
