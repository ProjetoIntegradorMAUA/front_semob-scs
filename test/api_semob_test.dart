import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:navbar/services/api_semob.dart';

void main() {
  test('login, perfil e sessão expirada seguem o contrato da API', () async {
    var consultas = 0;
    final api = ApiSemob(
      url: 'http://localhost:8000/api/v1',
      client: MockClient((request) async {
        expect(request.url.path.startsWith('/api/v1/'), isTrue);
        if (request.url.path.endsWith('/auth/login')) {
          expect(request.method, 'POST');
          expect(jsonDecode(request.body), {
            'email': 'gestor@semob.test',
            'senha': 'senha-correta',
          });
          return http.Response(jsonEncode({'access_token': 'token-real'}), 200);
        }
        expect(request.headers['Authorization'], 'Bearer token-real');
        consultas++;
        return consultas == 1
            ? http.Response(jsonEncode({'nome': 'Gestor SEMOB'}), 200)
            : http.Response(jsonEncode({'detail': 'Token expirado.'}), 401);
      }),
    );

    await api.entrar(' gestor@semob.test ', 'senha-correta');
    expect(
      (await api.get('/auth/me', autenticado: true)).texto('nome'),
      'Gestor SEMOB',
    );
    await expectLater(
      api.get('/auth/me', autenticado: true),
      throwsA(isA<ErroApi>()),
    );
    expect(api.sessao.value, isNull);
  });

  test('sem token a API bloqueia operações protegidas', () async {
    final api = ApiSemob(
      client: MockClient((_) async {
        fail('Não deve enviar requisição sem sessão.');
      }),
    );
    await expectLater(
      api.get('/auth/me', autenticado: true),
      throwsA(isA<ErroApi>()),
    );
  });
}
