// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility that Flutter provides. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:simple_pong/main.dart';

void main() {
  testWidgets('Pong app renders title and initial score',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Simple Pong'), findsOneWidget);
    expect(find.text('Score: 0'), findsOneWidget);
  });
}
