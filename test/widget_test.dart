// Basic smoke test for the Vaidya app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vaidya/main.dart';

void main() {
  testWidgets('App builds and shows the splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const VaidyaApp());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
