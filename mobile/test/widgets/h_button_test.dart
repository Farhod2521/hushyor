// HButton variantlarining asosiy xatti-harakati.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hushyor/core/widgets/h_button.dart';

void main() {
  testWidgets('primary bosilganda onPressed chaqiriladi', (tester) async {
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HButton(
            label: 'Boshlash',
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Boshlash'));
    expect(pressed, isTrue);
  });

  testWidgets("onPressed null bo'lsa tugma o'chirilgan", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HButton(label: 'Boshlash', onPressed: null),
        ),
      ),
    );

    final finder = find.byType(TextButton);
    final button = tester.widget<TextButton>(finder);
    expect(button.onPressed, isNull);
  });
}
