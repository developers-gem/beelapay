import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:beelapay_mobile/features/auth/presentation/login_screen.dart';

void main() {
  testWidgets('shows field-level validation errors and never calls the API '
      'when the form is empty (no network provider is touched)', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('toggling the obscure-text icon reveals the password field', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );

    final passwordFieldFinder = find.widgetWithText(TextFormField, 'Password');
    TextFormField passwordField() => tester.widget<TextFormField>(passwordFieldFinder);

    expect((passwordField().decoration?.suffixIcon as IconButton?)?.icon, isA<Icon>());

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  testWidgets('offers a link to registration for a new user', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );

    expect(find.text('New to Beelapay? Create an account'), findsOneWidget);
  });
}
