// This is a basic Flutter widget test.
//
// Since this app requires hardware (camera) and permissions,
// integration testing on a real device is recommended.

import 'package:flutter_test/flutter_test.dart';
import 'package:onesec_a_day/main.dart';

void main() {
  testWidgets('App launches without crashing', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const OneSecApp());

    // Verify the app shows something (loading screen with app name)
    expect(find.text('OneSec'), findsOneWidget);
  });
}
