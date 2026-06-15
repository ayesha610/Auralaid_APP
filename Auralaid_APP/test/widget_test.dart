import 'package:flutter_test/flutter_test.dart';

import 'package:auralaid_mobile/main.dart';

void main() {
  testWidgets('AuralaidApp smoke: welcome shell loads', (tester) async {
    await tester.pumpWidget(const AuralaidApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Auralaid'), findsWidgets);
    expect(find.textContaining('Bionic'), findsOneWidget);
  });
}
