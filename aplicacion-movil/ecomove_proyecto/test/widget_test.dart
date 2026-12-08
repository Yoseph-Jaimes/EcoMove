import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecomove_proyecto/main.dart';

void main() {
  testWidgets('La app EcoMove arranca correctamente', (WidgetTester tester) async {
    // Construimos la app. Le pasamos los parámetros que pide tu main.dart
    await tester.pumpWidget(const MyApp(temaOscuro: false, modoGuardado: 'cliente'));
    
    // Solo verificamos que la app se cargue y muestre el MaterialApp
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}