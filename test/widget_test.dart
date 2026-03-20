// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cropai/app.dart';

void main() {
  testWidgets('app renders home shell', (WidgetTester tester) async {
    await tester.pumpWidget(const CropAIApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('CropAI Field Desk'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
