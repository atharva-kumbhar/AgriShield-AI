import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';
import 'package:mobile/label_review.dart';

void main() {
  testWidgets('home opens the working manual review path', (tester) async {
    await tester.pumpWidget(const AgriShieldApp());
    final action = find.text('Enter label details');
    for (var i = 0; i < 20 && action.hitTestable().evaluate().isEmpty; i++) {
      await tester.drag(
        find.byKey(const ValueKey('home-scroll')),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(LabelReviewPage), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Brand'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('home remains scrollable with enlarged phone text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(body: HomePage(onSelectTab: (_) {})),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Enter label details'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
