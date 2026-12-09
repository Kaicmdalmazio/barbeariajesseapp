import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:barbeshop/view/login_screen.dart';

void main() {
  testWidgets('login mostra a marca e os campos necessários', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('JESSÉ BARBEARIA'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('ENTRAR'), findsOneWidget);
  });
}
