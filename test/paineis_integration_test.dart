import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:navbar/models/periodo_api.dart';
import 'package:navbar/pages/alertas_operacionais.dart';
import 'package:navbar/pages/analise_passageiros.dart';
import 'package:navbar/pages/configuracoes.dart';
import 'package:navbar/pages/dashboard_geral.dart';
import 'package:navbar/pages/indicadores_financeiros.dart';
import 'package:navbar/pages/operacao_frota.dart';
import 'package:navbar/pages/relatorios_gerenciais.dart';
import 'package:navbar/services/api_semob.dart';
import 'package:navbar/services/dados_paineis_api.dart';
import 'package:navbar/widgets/app_theme.dart';

import 'api_fixture.dart';

void main() {
  late ApiSemob original;

  setUp(() {
    original = ApiSemob.instance;
    ApiSemob.instance = apiFixture()..definirToken('token-de-teste');
  });

  tearDown(() => ApiSemob.instance = original);

  testWidgets('gerar relatório baixa o arquivo assim que ele fica disponível', (
    tester,
  ) async {
    const relatorio = {
      'id': 'r1',
      'status': 'completed',
      'file_name': 'relatorio.pdf',
      'content_type': 'application/pdf',
      'start_date': '2026-08-01',
      'end_date': '2026-08-31',
      'created_at': '2026-08-31T12:00:00Z',
      'report_type': 'consolidated',
      'format': 'pdf',
    };
    final download = Completer<http.Response>();
    final requisicoes = <String>[];
    var pronto = false;
    http.Response respostaJson(Object corpo, [int status = 200]) =>
        http.Response.bytes(utf8.encode(jsonEncode(corpo)), status);

    ApiSemob.instance = apiFixture(
      responder: (pedido) {
        final rota = pedido.url.path;
        if (!rota.startsWith('/api/v1/reports')) return null;
        requisicoes.add('${pedido.method} $rota');
        expect(pedido.headers['Authorization'], 'Bearer token-de-teste');
        return switch ((pedido.method, rota)) {
          ('POST', '/api/v1/reports') => respostaJson({
            ...relatorio,
            'status': 'pending',
            'file_name': null,
          }, 201),
          ('GET', '/api/v1/reports/r1') => respostaJson(relatorio),
          ('GET', '/api/v1/reports/r1/download') => download.future,
          ('GET', '/api/v1/reports') => respostaJson({
            'items': [if (pronto) relatorio],
          }),
          _ => throw StateError('Rota inesperada: $rota'),
        };
      },
    )..definirToken('token-de-teste');
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(body: RelatoriosGerenciaisPage()),
      ),
    );
    await tester.pumpAndSettle();

    final botao = find.byKey(const Key('botao-gerar-relatorio'));
    await tester.tap(botao);
    await tester.pump();
    expect(find.text('Gerando relatório…'), findsOneWidget);
    expect(requisicoes, ['GET /api/v1/reports', 'POST /api/v1/reports']);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Baixando relatório…'), findsOneWidget);
    expect(tester.widget<FilledButton>(botao).onPressed, isNull);
    expect(requisicoes.skip(2), [
      'GET /api/v1/reports/r1',
      'GET /api/v1/reports/r1/download',
    ]);

    pronto = true;
    download.complete(respostaJson({'detail': 'Arquivo indisponível.'}, 410));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível baixar o relatório: Arquivo indisponível.'),
      findsOneWidget,
    );
    expect(find.text('Download concluído'), findsNothing);
    expect(find.byTooltip('Baixar novamente'), findsOneWidget);
    expect(tester.widget<FilledButton>(botao).onPressed, isNotNull);
  });

  test('os contratos das séries alimentam todos os painéis', () async {
    final periodo = PeriodoApi.mes(2026, 8);
    final periodos = await ApiSemob.instance.periodos([
      'operations',
      'passengers',
      'financials',
    ]);
    expect(periodos.single.rotulo, 'Agosto/2026');
    final dashboard = await DadosPaineisApi.dashboard(periodo);
    expect(dashboard.mes.viagensRealizadas, 98);
    expect(dashboard.criticos, 1);
    expect((await DadosPaineisApi.frota(periodo)).faixas.single.nome, 'Manhã');
    expect((await DadosPaineisApi.passageiros(periodo)).passageirosTotal, 17);
    expect(
      (await DadosPaineisApi.financeiro(periodo, periodos)).mes.totalVendas,
      1000,
    );
    expect((await DadosPaineisApi.alertas()).single.id, 'a1');
  });

  for (final item in <(String, Widget)>[
    ('Dashboard de Operação', const DashboardGeralPage()),
    ('Operação da Frota', const OperacaoFrotaPage()),
    ('Análise de Passageiros', const AnalisePassageirosPage()),
    ('Indicadores Financeiros', const IndicadoresFinanceirosPage()),
    ('Alertas Operacionais', const AlertasOperacionaisPage()),
    ('Relatórios Gerenciais', const RelatoriosGerenciaisPage()),
    ('Configurações', const ConfiguracoesPage()),
  ]) {
    testWidgets('${item.$1} renderiza dados recebidos da API', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(body: item.$2),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text(item.$1), findsWidgets);
    });
  }
}
