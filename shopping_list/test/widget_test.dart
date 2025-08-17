// Basic smoke tests for app titles without hitting network.
import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_list/main.dart';

void main() {
  // Since ShoppingListApp requires Supabase init, we only test the static title
  // of MissingConfigApp which does not require network.
  testWidgets('MissingConfigApp shows setup title', (WidgetTester tester) async {
    await tester.pumpWidget(const MissingConfigApp());
    expect(find.text('Shopping List - Setup'), findsOneWidget);
  });

  // Optional: Ensure MaterialApp builds for ShoppingListApp widget tree title.
  testWidgets('ShoppingListApp has title', (WidgetTester tester) async {
    // Wrap with Directionality if necessary; here MaterialApp is inside
    await tester.pumpWidget(const ShoppingListApp());
    expect(find.text('Shopping List'), findsOneWidget);
  });
}
