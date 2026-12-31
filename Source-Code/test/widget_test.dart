import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:rationwise/app.dart';

void main() {
  testWidgets('RATIONWISE splash renders branding', (tester) async {
    await tester.pumpWidget(const RationWiseApp());
    await tester.pump();

    expect(find.text('RATIONWISE'), findsOneWidget);
    expect(find.text('Smart supply. Secure households.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
