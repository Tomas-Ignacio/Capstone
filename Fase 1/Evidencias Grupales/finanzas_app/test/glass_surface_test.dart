import 'package:finanzas_app/ui/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GlassSurface keeps its child visible behind a clipped blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: GlassSurface(child: Text('Resumen financiero'))),
      ),
    );

    expect(find.text('Resumen financiero'), findsOneWidget);
    expect(find.byType(ClipRRect), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
