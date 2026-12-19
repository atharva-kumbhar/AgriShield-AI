import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/product_details.dart';
import 'package:mobile/label_review.dart';

Map<String, dynamic> record(int id, String brand, String ingredient) => {
  'product_id': id,
  'brand': brand,
  'status': 'manufacturer_documented',
  'source_scope': 'manufacturer_product_page',
  'record_fields': {
    'brand': brand,
    'ingredient': ingredient,
    'concentration': id == 1 ? '18.5% w/w' : '25%',
    'formulation': id == 1 ? 'SC' : 'WG',
    'manufacturer': null,
    'registration_id': null,
  },
  'human_confirmation_required': true,
  'registration_reviewed': false,
  'sources': [
    {
      'source_id': id,
      'publisher': 'Fixture publisher $id',
      'url': 'https://example.org/fixture-product-$id',
      'title': 'Fixture identity source $id',
      'retrieved_at': '2026-12-17T00:00:00',
      'evidence_type': 'manufacturer_product_page',
      'notes': 'Fixture excerpt; not an authenticity verdict.',
    },
  ],
  'field_evidence': [
    {
      'field_name': 'ingredient',
      'reference_value': ingredient,
      'source_id': id,
      'outcome': 'manufacturer_stated',
      'explanation': 'Fixture source wording for $ingredient',
    },
  ],
  'documented_uses': [],
  'limitations': ['Fixture identity only; no dose or crop-use recommendation.'],
};

http.Response jsonResponse(Map<String, dynamic> data) => http.Response(
  jsonEncode(data),
  200,
  headers: {'content-type': 'application/json'},
);

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
}

void main() {
  setUp(() => comparisonPicks.value = []);
  tearDown(() => comparisonPicks.value = []);

  testWidgets('catalogue fetch opens corresponding source-linked detail', (
    tester,
  ) async {
    final requested = <String>[];
    final alpha = record(1, 'Fixture Alpha', 'Fixture ingredient A');
    final client = MockClient((request) async {
      requested.add(request.url.path);
      if (request.url.path.endsWith('/catalogue')) {
        return jsonResponse({
          'products': [alpha],
          'count': 1,
        });
      }
      if (request.url.path.endsWith('/products/1')) return jsonResponse(alpha);
      return http.Response('Not found', 404);
    });
    await tester.pumpWidget(MaterialApp(home: CataloguePage(client: client)));
    await tester.pumpAndSettle();
    expect(find.text('Fixture Alpha'), findsOneWidget);
    await scrollTo(tester, find.text('Fixture Alpha'));
    await tester.tap(find.text('Fixture Alpha'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailsPage), findsOneWidget);
    expect(requested, ['/api/v1/catalogue', '/api/v1/products/1']);
    expect(
      find.text('Fixture source wording for Fixture ingredient A'),
      findsOneWidget,
    );
    expect(find.text('Not documented in this reference'), findsNWidgets(2));
    expect(find.text('Fixture identity source 1'), findsOneWidget);
    expect(find.textContaining('2026-12-17'), findsOneWidget);
    expect(find.text('https://example.org/fixture-product-1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'detail comparison selection toggles and retains actual identity',
    (tester) async {
      final alpha = record(1, 'Fixture Alpha', 'Fixture ingredient A');
      final client = MockClient((request) async => jsonResponse(alpha));
      await tester.pumpWidget(
        MaterialApp(home: ProductDetailsPage(productId: 1, client: client)),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Add to comparison'));
      await tester.tap(find.text('Add to comparison'));
      await tester.pumpAndSettle();
      expect(comparisonPicks.value, hasLength(1));
      expect(
        comparisonPicks.value.single['record_fields'],
        alpha['record_fields'],
      );
      expect(find.text('Compare (1/2)'), findsOneWidget);
      await tester.tap(find.text('Remove from comparison'));
      await tester.pumpAndSettle();
      expect(comparisonPicks.value, isEmpty);
      expect(find.text('Compare (0/2)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'comparison shows both identities and remove clears the selection',
    (tester) async {
      comparisonPicks.value = [
        record(1, 'Fixture Alpha', 'Fixture ingredient A'),
        record(2, 'Fixture Beta', 'Fixture ingredient B'),
      ];
      await tester.pumpWidget(const MaterialApp(home: ComparisonPage()));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Fixture ingredient A'));
      expect(find.text('Fixture ingredient A'), findsOneWidget);
      expect(find.text('Fixture ingredient B'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('18.5% w/w'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('18.5% w/w'));
      expect(find.text('18.5% w/w'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      await scrollTo(
        tester,
        find.byKey(const ValueKey('compare-manufacturer')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('compare-manufacturer')),
          matching: find.text('Not documented'),
        ),
        findsNWidgets(2),
      );
      await tester.scrollUntilVisible(
        find.byTooltip('Remove Fixture Alpha from comparison'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Remove Fixture Alpha from comparison'));
      await tester.pumpAndSettle();
      expect(comparisonPicks.value, hasLength(1));
      expect(
        find.text(
          '1 of 2 selected. Open a product reference and add it to comparison.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Remove Fixture Beta from comparison'));
      await tester.pumpAndSettle();
      expect(comparisonPicks.value, isEmpty);
      expect(
        find.text(
          '0 of 2 selected. Open a product reference and add it to comparison.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'record without evidence is not described as manufacturer documented',
    (tester) async {
      final unknown = record(9, 'Unreviewed fixture', 'Unknown ingredient');
      unknown['sources'] = [];
      unknown['field_evidence'] = [];
      unknown['source_scope'] = 'unknown';
      unknown['status'] = 'insufficient_evidence';
      final client = MockClient((request) async => jsonResponse(unknown));
      await tester.pumpWidget(
        MaterialApp(home: ProductDetailsPage(productId: 9, client: client)),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Unreviewed catalogue identity.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Manufacturer-documented identity.'),
        findsNothing,
      );
      expect(
        find.text('No supporting source is attached to this record.'),
        findsOneWidget,
      );
      expect(find.text('Open source'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed catalogue fetch can retry without inventing records', (
    tester,
  ) async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('Unavailable', 503);
      return jsonResponse({'products': [], 'count': 0});
    });
    await tester.pumpWidget(MaterialApp(home: CataloguePage(client: client)));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not load this catalogue record.'),
      findsOneWidget,
    );
    await scrollTo(tester, find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(
      find.text('No source records have been imported in this workspace.'),
      findsOneWidget,
    );
    expect(find.text('Fixture Alpha'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'OCR fields prefill and raw text remains inspectable and correctable',
    (tester) async {
      final client = MockClient(
        (request) async =>
            jsonResponse({'candidates': [], 'status': 'not_found'}),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: LabelReviewPage(
            client: client,
            initialFields: const {
              'brand': 'OCR fixture bramd',
              'ingredient': 'Fixture ingredient A',
              'concentration': '18.5%',
            },
            extractedText: 'RAW OCR FIXTURE TEXT WITH RECOGNITION ERRORS',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('label-brand')))
            .controller!
            .text,
        'OCR fixture bramd',
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('label-ingredient')),
            )
            .controller!
            .text,
        'Fixture ingredient A',
      );
      final expansion = find.text('Read the original recognised text');
      await scrollTo(tester, expansion);
      await tester.tap(expansion);
      await tester.pumpAndSettle();
      expect(
        find.text('RAW OCR FIXTURE TEXT WITH RECOGNITION ERRORS'),
        findsOneWidget,
      );
      final brand = find.byKey(const ValueKey('label-brand'));
      await tester.ensureVisible(brand);
      await tester.enterText(brand, 'Corrected fixture brand');
      await tester.pump();
      expect(
        tester.widget<TextFormField>(brand).controller!.text,
        'Corrected fixture brand',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
