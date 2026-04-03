import 'package:flutter_test/flutter_test.dart';
import 'package:restapp_flutter/main.dart';

void main() {
  testWidgets('RestApp builds', (tester) async {
    await tester.pumpWidget(const RestApp());
    expect(find.text('Smart dining starts here'), findsOneWidget);
  });
}
