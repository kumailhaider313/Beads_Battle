import 'package:flutter_test/flutter_test.dart';
import 'package:beads_12/main.dart';

void main() {
  testWidgets('Beads Battle smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const TwelveBeadsGame());

    // Verify that Beads Battle title is found.
    expect(find.text('Beads Battle'), findsOneWidget);
  });
}
