import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:auralaid_mobile/screens/transcription_screen.dart';

void main() {
  testWidgets('TranscriptionScreen shows OLED shell and EN/UR toggles',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TranscriptionScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Offline captions'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('UR'), findsOneWidget);
    expect(find.textContaining('on-device'), findsOneWidget);
  });

  testWidgets('UR toggle requests RTL directionality', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TranscriptionScreen()),
    );
    await tester.pump();
    await tester.tap(find.text('UR'));
    await tester.pump();

    final dirs = tester.widgetList<Directionality>(
      find.byType(Directionality),
    );
    expect(
      dirs.any((d) => d.textDirection == TextDirection.rtl),
      isTrue,
    );
  });
}
