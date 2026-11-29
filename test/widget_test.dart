import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:navbar/main.dart';
import 'package:navbar/pages/login.dart';
import 'package:navbar/services/api_semob.dart';
import 'package:navbar/widgets/app_theme.dart';

void main() {
  testWidgets('o aplicativo inicia na tela de login', (tester) async {
    ApiSemob.instance.definirToken(null);
    await tester.pumpWidget(const MyApp());
    expect(find.text('Bem-vindo'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('o app volta ao login ao encerrar a sessão', (tester) async {
    ApiSemob.instance.definirToken(null);
    await tester.pumpWidget(const MyApp());
    ApiSemob.instance.definirToken('token-de-teste');
    await tester.pump();
    expect(find.text('Dashboard de Operação'), findsOneWidget);
    ApiSemob.instance.definirToken(null);
    await tester.pump();
    expect(find.text('Bem-vindo'), findsOneWidget);
  });

  testWidgets('login rejeitado mantém a tela de entrada', (tester) async {
    final api = ApiSemob(
      url: 'http://localhost:8000/api/v1',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'E-mail ou senha inválidos.'}),
          401,
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: LoginPage(api: api),
    ));
    await tester.enterText(find.byType(TextField).at(0), 'gestor@semob.test');
    await tester.enterText(find.byType(TextField).at(1), 'senha-incorreta');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Bem-vindo'), findsOneWidget);
    expect(api.sessao.value, isNull);
  });

  testWidgets('login válido abre sessão com o token retornado', (tester) async {
    final api = ApiSemob(
      url: 'http://localhost:8000/api/v1',
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/login');
        expect(jsonDecode(request.body), {
          'email': 'gestor@semob.test',
          'senha': 'senha-correta',
        });
        return http.Response(jsonEncode({'access_token': 'token-real'}), 200);
      }),
    );
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: LoginPage(api: api),
    ));
    await tester.enterText(find.byType(TextField).at(0), ' gestor@semob.test ');
    await tester.enterText(find.byType(TextField).at(1), 'senha-correta');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(api.sessao.value, isNotNull);
  });
}
