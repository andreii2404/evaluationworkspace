import 'dart:async';

import 'package:evaluationworkspace/screens/auth_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<SupabaseClient> _client(WidgetTester tester) async =>
    (await tester.runAsync(
      () async => SupabaseClient(
        'https://example.test',
        'test-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
    ))!;

void main() {
  for (final register in [false, true]) {
    testWidgets(
      'Google stays visible when its settings cannot be reached on ${register ? 'signup' : 'login'}',
      (tester) async {
        final client = await _client(tester);
        final ready = Completer<bool>();
        var attempts = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: AuthScreen(
              client: client,
              initiallyRegister: register,
              checkGoogleAvailability: () {
                attempts++;
                return attempts == 1
                    ? Future<bool>.error(TimeoutException('Timed out'))
                    : ready.future;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(
          find.textContaining('Couldn’t check sign-in options'),
          findsOneWidget,
        );
        expect(
          tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
          isNotNull,
        );

        final retry = find.text('Retry sign-in options');
        await tester.ensureVisible(retry);
        await tester.tap(retry);
        await tester.pump();
        expect(attempts, 2);
        ready.complete(true);
        await tester.pumpAndSettle();
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(
          find.textContaining('Couldn’t check sign-in options'),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(client.dispose);
      },
    );
  }

  testWidgets('an explicitly disabled provider displays its status', (
    tester,
  ) async {
    final client = await _client(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          client: client,
          checkGoogleAvailability: () async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Google sign-in is currently unavailable.'),
      findsOneWidget,
    );
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(client.dispose);
  });
}
