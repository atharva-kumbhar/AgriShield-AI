import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/label_review.dart';

Finder field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> enterField(WidgetTester tester, String label, String value) async {
  await tester.ensureVisible(field(label));
  await tester.enterText(field(label), value);
  await tester.pump();
}

Future<void> compare(WidgetTester tester) async {
  final button = find.text('Compare label fields');
  await tester.scrollUntilVisible(
    button,
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
}

Future<void> showPage(WidgetTester tester, http.Client client) async {
  await tester.pumpWidget(MaterialApp(home: LabelReviewPage(client: client)));
}

http.Response response(Map<String, dynamic> data) => http.Response(
  jsonEncode(data),
  200,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> candidateResponse() => {
  'status': 'insufficient_evidence',
  'candidates': [
    {
      'product_id': 17,
      'brand': 'Synthetic record A',
      'status': 'insufficient_evidence',
      'score': 0.93,
      'record_fields': {
        'brand': 'Synthetic record A',
        'ingredient': 'Catalogue ingredient B',
        'concentration': '20%',
        'formulation': 'SC',
        'manufacturer': null,
        'registration_id': null,
      },
      'fields': {'brand': 1.0, 'ingredient': 0.1},
      'missing_fields': ['manufacturer', 'registration_id'],
      'conflicts': ['ingredient'],
      'method': 'weighted_normalized_fuzzy',
      'human_confirmation_required': true,
    },
  ],
};

void main() {
  testWidgets('blank label cannot call matching API', (tester) async {
    var calls = 0;
    await showPage(
      tester,
      MockClient((request) async {
        calls++;
        return response({'status': 'not_found', 'candidates': []});
      }),
    );
    await compare(tester);
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(
      find.textContaining(RegExp('at least one', caseSensitive: false)),
      findsWidgets,
    );
  });

  testWidgets('six label values are posted to the matching endpoint', (
    tester,
  ) async {
    http.Request? captured;
    await showPage(
      tester,
      MockClient((request) async {
        captured = request;
        return response({'status': 'not_found', 'candidates': []});
      }),
    );
    final fields = {
      'Brand': 'Example A',
      'Active ingredient': 'Example ingredient',
      'Concentration': '10%',
      'Formulation': 'SC',
      'Manufacturer': 'Example maker',
      'Registration number': 'TEST-17',
    };
    for (final entry in fields.entries) {
      await enterField(tester, entry.key, entry.value);
    }
    await compare(tester);
    await tester.pumpAndSettle();
    expect(captured, isNotNull);
    expect(captured!.method, 'POST');
    expect(captured!.url.path, endsWith('/products/match'));
    expect(jsonDecode(captured!.body), {
      'brand': 'Example A',
      'ingredient': 'Example ingredient',
      'concentration': '10%',
      'formulation': 'SC',
      'manufacturer': 'Example maker',
      'registration_id': 'TEST-17',
    });
    expect(find.text('Synthetic record A'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('service failure preserves fields and allows another attempt', (
    tester,
  ) async {
    var calls = 0;
    await showPage(
      tester,
      MockClient((request) async {
        calls++;
        if (calls == 1) return http.Response('Unavailable', 503);
        return response({'status': 'not_found', 'candidates': []});
      }),
    );
    await enterField(tester, 'Brand', 'Keep my label');
    await compare(tester);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field('Brand')).controller!.text,
      'Keep my label',
    );
    await compare(tester);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'candidate compares entered and catalogue fields with confirmation',
    (tester) async {
      await showPage(
        tester,
        MockClient((request) async => response(candidateResponse())),
      );
      await enterField(tester, 'Brand', 'Synthetic record A');
      await enterField(tester, 'Active ingredient', 'Label ingredient A');
      await compare(tester);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Catalogue ingredient B'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Catalogue ingredient B'), findsWidgets);
      expect(find.textContaining('Label ingredient A'), findsWidgets);
      expect(
        find.textContaining(
          RegExp('Human review required', caseSensitive: false),
        ),
        findsWidgets,
      );
      expect(
        find.textContaining(
          RegExp('Difference to review', caseSensitive: false),
        ),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('editing a label invalidates an outstanding comparison', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    await showPage(tester, MockClient((request) => pending.future));
    await enterField(tester, 'Brand', 'Old input');
    await compare(tester);
    await enterField(tester, 'Brand', 'New input');
    pending.complete(response(candidateResponse()));
    await tester.pumpAndSettle();
    expect(find.text('Synthetic record A'), findsNothing);
    expect(
      tester.widget<TextField>(field('Brand')).controller!.text,
      'New input',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty candidates never imply verification', (tester) async {
    await showPage(
      tester,
      MockClient(
        (request) async => response({'status': 'not_found', 'candidates': []}),
      ),
    );
    await enterField(tester, 'Brand', 'Unknown label');
    await compare(tester);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No matching catalogue records'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No matching catalogue records'), findsOneWidget);
    expect(find.text('Human review required'), findsNothing);
    expect(find.text('Verified'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow screen with doubled text remains scrollable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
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
        home: LabelReviewPage(
          client: MockClient(
            (request) async =>
                response({'status': 'not_found', 'candidates': []}),
          ),
        ),
      ),
    );
    await tester.scrollUntilVisible(
      field('Brand'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await enterField(tester, 'Brand', 'Narrow screen label');
    await compare(tester);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No matching catalogue records'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No matching catalogue records'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
