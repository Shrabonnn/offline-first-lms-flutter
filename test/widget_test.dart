import 'package:flutter_test/flutter_test.dart';
import 'package:lms_app/main.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('LMS app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      const LmsApp(hasSession: false),
    );

    expect(find.byType(LmsApp), findsOneWidget);
  });
}