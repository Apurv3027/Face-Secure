import 'package:flutter_test/flutter_test.dart';
import 'package:face_secure/app.dart';

void main() {
  testWidgets('FaceSecureApp compile and load smoke test', (WidgetTester tester) async {
    // Verify that the widget tree pumps successfully without throwing errors
    await tester.pumpWidget(const FaceSecureApp());
  });
}
