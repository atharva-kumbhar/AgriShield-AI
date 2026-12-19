import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('home presents the primary farmer actions', (tester) async {
    await tester.pumpWidget(const AgriShieldApp());
    expect(find.text('Scan a product'), findsOneWidget);
    expect(find.text('Search pesticide'), findsOneWidget);
    expect(find.text('Explore crops'), findsOneWidget);
  });
}
