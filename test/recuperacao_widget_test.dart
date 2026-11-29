import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:navbar/pages/login.dart';
import 'package:navbar/services/api_semob.dart';
import 'package:navbar/widgets/app_theme.dart';

void main() {
  testWidgets('usuário solicita código e redefine senha pela API', (
    tester,
  ) async {
    final requests = <String>[];
    final original = ApiSemob.instance;
    final api = ApiSemob(
      client: MockClient((request) async {
        requests.add(request.url.path);
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        expect(data['email'], 'gestor@semob.com.br');
        if (request.url.path.endsWith('/confirm')) {
          expect(data['codigo'], '123456');
          expect(data['nova_senha'], 'nova-senha-123');
          return http.Response('', 204);
        }
        return http.Response('{}', 202);
      }),
    );
    ApiSemob.instance = api;
    addTearDown(() => ApiSemob.instance = original);
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(Brightness.light), home: const LoginPage()),
    );

    await tester.tap(find.text('Esqueci minha senha'));
    await tester.pumpAndSettle();
    expect(find.text('Esqueceu a senha?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'gestor@semob.com.br');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Redefinir senha'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.enterText(find.byType(TextField).at(1), 'nova-senha-123');
    await tester.enterText(find.byType(TextField).at(2), 'nova-senha-123');
    await tester.tap(find.text('Salvar nova senha'));
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo'), findsOneWidget);
    expect(requests, [
      '/api/v1/auth/password-recovery/request',
      '/api/v1/auth/password-recovery/confirm',
    ]);
    expect(tester.takeException(), isNull);
  });
}
