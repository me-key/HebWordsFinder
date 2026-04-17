import 'package:flutter_test/flutter_test.dart';

import 'package:heb_words_finder/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const HebWordsFinder());
    expect(find.text('מוצא מילים'), findsWidgets);
  });
}
