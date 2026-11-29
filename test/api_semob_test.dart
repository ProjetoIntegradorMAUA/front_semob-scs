import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:navbar/services/api_semob.dart';

void main() {
  test('recuperação solicita e confirma código sem autenticação', () async {
    final rotas = <String>[];
    final api = ApiSemob(
      url: 'http://localhost:8000/api/v1',
      client: MockClient((request) async {
        rotas.add(request.url.path);
        expect(request.headers.containsKey('Authorization'), isFalse);
        final dados = jsonDecode(request.body) as Map<String, dynamic>;
        expect(dados['email'], 'gestor@semob.com.br');
        if (request.url.path.endsWith('/confirm')) {
          expect(dados['codigo'], '123456');
          expect(dados['nova_senha'], 'nova-senha-123');
          return http.Response('', 204);
        }
        return http.Response(
          jsonEncode({'message': 'Se a conta existir, enviaremos um código.'}),
          202,
        );
      }),
    );
    await api.solicitarRecuperacao(' gestor@semob.com.br ');
    await api.confirmarRecuperacao(
      'gestor@semob.com.br',
      '123456',
      'nova-senha-123',
      'nova-senha-123',
    );
    expect(rotas, [
      '/api/v1/auth/password-recovery/request',
      '/api/v1/auth/password-recovery/confirm',
    ]);
  });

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
