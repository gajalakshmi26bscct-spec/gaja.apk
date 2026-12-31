import 'package:flutter_test/flutter_test.dart';
import 'package:rationwise/app.dart';

void main() {
  testWidgets('RATIONWISE app shell renders navigation', (tester) async {
    await tester.pumpWidget(const RationWiseApp());

    expect(find.text('RATIONWISE'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Rations'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
  });
}
