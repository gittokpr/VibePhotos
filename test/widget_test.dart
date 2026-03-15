import 'package:flutter_test/flutter_test.dart';

import 'package:photos/main.dart';

void main() {
  testWidgets('App shows Photos App text', (WidgetTester tester) async {
    await tester.pumpWidget(const PhotosApp());

    expect(find.text('Photos App'), findsOneWidget);
  });
}
