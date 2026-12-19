import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/main.dart';
import 'package:mobile/label_review.dart';

void main() {
  testWidgets('photo upload leads to editable recognised fields', (
    tester,
  ) async {
    http.Request? captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'status': 'success',
          'engine': 'tesseract',
          'extracted_text': 'Ingredient: Fixture text',
          'fields': {'ingredient': 'Fixture text'},
        }),
        200,
      );
    });
    final bytes = File(
      '../artifacts/ocr-synthetic-label.png',
    ).readAsBytesSync();
    await tester.pumpWidget(
      MaterialApp(
        home: ScanPage(client: client, initialImageBytes: bytes),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Read label'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Read label'));
    await tester.pumpAndSettle();
    expect(captured!.url.path, endsWith('/scans/ocr'));
    expect(captured!.method, 'POST');
    expect(captured!.headers['content-type'], contains('multipart/form-data'));
    expect(find.byType(LabelReviewPage), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('label-ingredient')))
          .controller!
          .text,
      'Fixture text',
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('unreadable OCR keeps image and allows manual correction path', (
    tester,
  ) async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({'status': 'no_text', 'extracted_text': '', 'fields': {}}),
        200,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ScanPage(
          client: client,
          initialImageBytes: File(
            '../artifacts/ocr-synthetic-label.png',
          ).readAsBytesSync(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Read label'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Read label'));
    await tester.pumpAndSettle();
    expect(find.byType(LabelReviewPage), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Enter label details instead'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('No readable text was found.'), findsOneWidget);
    await tester.tap(find.text('Enter label details instead'));
    await tester.pumpAndSettle();
    expect(find.byType(LabelReviewPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
