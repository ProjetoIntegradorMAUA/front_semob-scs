import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/periodo_api.dart';

typedef JsonApi = Map<String, dynamic>;

extension CamposApi on JsonApi {
  JsonApi objeto(String chave) => this[chave] as JsonApi;
  List<JsonApi> lista(String chave) => (this[chave] as List).cast<JsonApi>();
  String texto(String chave) => this[chave] as String;
  int inteiro(String chave) => this[chave] as int;
  double decimal(String chave) => (this[chave] as num).toDouble();
  DateTime data(String chave) => DateTime.parse(texto(chave));
}

class ErroApi implements Exception {
  final String mensagem;

  const ErroApi(this.mensagem);

  @override
  String toString() => mensagem;
}

String mensagemApi(Object? erro) => erro is ErroApi
    ? erro.mensagem
    : 'Não foi possível carregar os dados da API.';

class SessaoSemob {
  final String _token;
  const SessaoSemob._(this._token);
}

class ApiSemob {
  static const urlPadrao = String.fromEnvironment(
    'SEMOB_API_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );
  static ApiSemob instance = ApiSemob();

  final http.Client _client;
  final String _url;
  final _sessao = ValueNotifier<SessaoSemob?>(null);

  ApiSemob({http.Client? client, String url = urlPadrao})
    : _client = client ?? http.Client(),
      _url = url.replaceFirst(RegExp(r'/+$'), '');

  ValueListenable<SessaoSemob?> get sessao => _sessao;

  Future<void> entrar(String email, String senha) async {
    final resposta = await _enviar(
      'POST',
      '/auth/login',
      dados: {'email': email.trim(), 'senha': senha},
      autenticado: false,
    );
    final token = _objeto(resposta).texto('access_token');
    if (token.trim().isEmpty) {
      throw const ErroApi('A API não retornou uma sessão válida.');
    }
    definirToken(token);
  }

  Future<void> solicitarRecuperacao(String email) async {
    await _enviar(
      'POST',
      '/auth/password-recovery/request',
      dados: {'email': email.trim()},
      autenticado: false,
    );
  }

  Future<void> confirmarRecuperacao(
    String email,
    String codigo,
    String novaSenha,
    String confirmacao,
  ) async {
    await _enviar(
      'POST',
      '/auth/password-recovery/confirm',
      dados: {
        'email': email.trim(),
        'codigo': codigo.trim(),
        'nova_senha': novaSenha,
        'confirmacao_senha': confirmacao,
      },
      autenticado: false,
    );
  }

  /// Chame com o access_token retornado pela API ao entrar e com null ao sair.
  void definirToken(String? token) {
    final valor = token?.trim();
    if (_sessao.value?._token == valor) return;
    _sessao.value = valor == null || valor.isEmpty
        ? null
        : SessaoSemob._(valor);
  }

  Future<JsonApi> get(
    String rota, {
    Map<String, String>? parametros,
    bool autenticado = false,
  }) async {
    final resposta = await _enviar(
      'GET',
      rota,
      parametros: parametros,
      autenticado: autenticado,
    );
    return _objeto(resposta);
  }

  Future<JsonApi> salvar(String metodo, String rota, JsonApi dados) async {
    final resposta = await _enviar(
      metodo,
      rota,
      dados: dados,
      autenticado: true,
    );
    return _objeto(resposta);
  }

  Future<void> alterarSenha(
    String atual,
    String nova,
    String confirmacao,
  ) async {
    final sessao = _sessao.value;
    await _enviar(
      'PUT',
      '/auth/me/password',
      dados: {
        'senha_atual': atual,
        'nova_senha': nova,
        'confirmacao_senha': confirmacao,
      },
      autenticado: true,
    );
    if (_sessao.value == sessao) definirToken(null);
  }

  Future<Uint8List> baixarRelatorio(String id) async {
    final resposta = await _enviar(
      'GET',
      '/reports/${Uri.encodeComponent(id)}/download',
      autenticado: true,
    );
    return resposta.bodyBytes;
  }

  Future<List<PeriodoApi>> periodos(List<String> series) async {
    final cobertura = await get('/dashboard/data-coverage');
    final meses = <DateTime>{};
    for (final serie in series) {
      final dados = cobertura.objeto(serie);
      if (dados['start_date'] == null || dados['end_date'] == null) continue;
      final inicio = dados.data('start_date');
      final fim = dados.data('end_date');
      for (
        var mes = DateTime(inicio.year, inicio.month);
        !mes.isAfter(fim);
        mes = DateTime(mes.year, mes.month + 1)
      ) {
        meses.add(mes);
      }
    }
    final ordenados = meses.toList()..sort((a, b) => b.compareTo(a));
    return [for (final mes in ordenados) PeriodoApi.mes(mes.year, mes.month)];
  }

  /// Meses, quinzenas de 14 dias e semanas corridas dentro da cobertura.
  Future<List<PeriodoApi>> periodosFiltraveis(List<String> series) async {
    final meses = await periodos(series);
    if (meses.isEmpty) return const [];
    final cobertura = (await get('/dashboard/data-coverage'));
    final coberturas = [
      for (final serie in series)
        if (cobertura.objeto(serie)['start_date'] != null &&
            cobertura.objeto(serie)['end_date'] != null)
          (
            inicio: cobertura.objeto(serie).data('start_date'),
            fim: cobertura.objeto(serie).data('end_date'),
          ),
    ];
    if (coberturas.isEmpty) return meses;
    coberturas.sort((a, b) => a.inicio.compareTo(b.inicio));
    final inicio = coberturas.first.inicio;
    final fim = coberturas.reduce((a, b) => a.fim.isAfter(b.fim) ? a : b).fim;
    final opcoes = <PeriodoApi>[...meses];
    for (var mes = DateTime(inicio.year, inicio.month);
        !mes.isAfter(fim);
        mes = DateTime(mes.year, mes.month + 1)) {
      final ultimoDia = DateTime(mes.year, mes.month + 1, 0).day;
      for (final faixa in [(1, 14), (15, ultimoDia)]) {
        final inicioFaixa = DateTime(mes.year, mes.month, faixa.$1);
        final fimFaixa = DateTime(mes.year, mes.month, faixa.$2);
        final a = inicioFaixa.isBefore(inicio) ? inicio : inicioFaixa;
        final b = fimFaixa.isAfter(fim) ? fim : fimFaixa;
        if (b.isBefore(a)) continue;
        opcoes.add(PeriodoApi(a, b,
            descricao: 'Quinzena ${faixa.$1 == 1 ? '1' : '2'} · ${mes.month}/${mes.year}',
            frequencia: 'Quinzenal'));
      }
    }
    var semana = inicio;
    while (!semana.isAfter(fim)) {
      final fimSemana = semana.add(const Duration(days: 6));
      final efetivoFim = fimSemana.isAfter(fim) ? fim : fimSemana;
      opcoes.add(PeriodoApi(semana, efetivoFim,
          descricao: 'Semana · ${PeriodoApi.dataIso(semana)} a ${PeriodoApi.dataIso(efetivoFim)}',
          frequencia: 'Semanal'));
      semana = efetivoFim.add(const Duration(days: 1));
    }
    return opcoes..sort((a, b) => b.fim.compareTo(a.fim));
  }

  Future<http.Response> _enviar(
    String metodo,
    String rota, {
    Map<String, String>? parametros,
    JsonApi? dados,
    required bool autenticado,
  }) async {
    final sessao = _sessao.value;
    if (autenticado && sessao == null) {
      throw const ErroApi('Entre com sua conta para acessar esta função.');
    }
    final uri = Uri.parse('$_url$rota').replace(queryParameters: parametros);
    final pedido = http.Request(metodo, uri)..followRedirects = false;
    if (autenticado) {
      pedido.headers['Authorization'] = 'Bearer ${sessao!._token}';
    }
    if (dados != null) {
      pedido.headers['Content-Type'] = 'application/json; charset=utf-8';
      pedido.body = jsonEncode(dados);
    }
    final http.Response resposta;
    try {
      resposta = await _resposta(pedido).timeout(
        Duration(seconds: rota == '/reports' && metodo == 'POST' ? 60 : 15),
      );
    } on TimeoutException {
      throw const ErroApi('A API demorou para responder. Tente novamente.');
    } on http.ClientException {
      throw const ErroApi('Sem conexão com a API. Tente novamente.');
    }
    if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
      return resposta;
    }
    if (resposta.statusCode == 401 && autenticado) {
      if (_sessao.value == sessao) definirToken(null);
      throw const ErroApi('Sua sessão expirou. Entre novamente.');
    }
    Object? detalhe;
    try {
      detalhe = _objeto(resposta)['detail'];
    } on FormatException {
      detalhe = null;
    }
    throw ErroApi(
      detalhe is String && detalhe.isNotEmpty
          ? detalhe
          : 'A API retornou um erro (${resposta.statusCode}).',
    );
  }

  Future<http.Response> _resposta(http.Request pedido) async =>
      http.Response.fromStream(await _client.send(pedido));

  JsonApi _objeto(http.Response resposta) {
    final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
    if (dados is JsonApi) return dados;
    throw const FormatException('Resposta inválida da API.');
  }
}
