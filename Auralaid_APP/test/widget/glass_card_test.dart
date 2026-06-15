import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auralaid_mobile/theme/bionic_theme.dart';
import 'package:auralaid_mobile/widgets/glass_card.dart';

void main() {
  testWidgets('GlassCard renders child in dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: BionicTheme.darkTheme,
        home: Scaffold(
          body: GlassCard(
            child: const Text('Inside glass'),
          ),
        ),
      ),
    );
    expect(find.text('Inside glass'), findsOneWidget);
  });
}
