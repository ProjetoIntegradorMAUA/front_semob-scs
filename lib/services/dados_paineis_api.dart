import '../models/alerta.dart';
import '../models/dados_mes.dart';
import '../models/faixa_fcv.dart';
import '../models/linha_resumo.dart';
import '../models/periodo_api.dart';
import 'api_semob.dart';
import 'formatadores.dart';

typedef DadosDashboard = ({DadosMes mes, int criticos, int atencao});
typedef DadosFinanceiros = ({
  DadosMes mes,
  List<({String rotulo, double totalVendas})> meses,
  List<double> passageirosPorSemana,
});

class DadosPaineisApi {
  static ApiSemob get _api => ApiSemob.instance;

  static Future<DadosDashboard> dashboard(PeriodoApi periodo) async {
    final respostas = await Future.wait([
      _api.get('/dashboard/overview', parametros: periodo.parametros),
      _api.get('/analytics/passengers', parametros: periodo.parametros),
      _api.get(
        '/alerts',
        parametros: {
          ...periodo.parametros,
          'alert_status': 'open',
          'severity': 'critical',
          'page_size': '1',
        },
      ),
      _api.get(
        '/alerts',
        parametros: {
          ...periodo.parametros,
          'severity': 'attention',
          'page_size': '1',
        },
      ),
    ]);
    final resumo = respostas[0];
    final diarios = resumo.lista('daily');
    return (
      mes: _mes(
        periodo,
        operacao: diarios,
        programadas: 'scheduled_trips',
        realizadas: 'completed_trips',
        km: resumo.objeto('totals').decimal('total_km'),
        linhas: resumo.lista('top_lines'),
        passageiros: respostas[1].lista('daily'),
        financeiro: diarios,
      ),
      criticos: respostas[2].objeto('meta').inteiro('total'),
      atencao: respostas[3].objeto('meta').inteiro('total'),
    );
  }

  static Future<DadosMes> frota(PeriodoApi periodo) async {
    final dados = await _api.get(
      '/analytics/operations',
      parametros: periodo.parametros,
    );
    return _mes(
      periodo,
      operacao: dados.lista('daily'),
      km: dados.objeto('totals').decimal('total_km'),
      linhas: dados.lista('lines'),
      faixas: dados.lista('time_bands'),
    );
  }

  static Future<DadosMes> passageiros(PeriodoApi periodo) async {
    final dados = await _api.get(
      '/analytics/passengers',
      parametros: periodo.parametros,
    );
    return _mes(
      periodo,
      passageiros: dados.lista('daily'),
      oferta: dados.lista('hourly_supply'),
    );
  }

  static Future<DadosFinanceiros> financeiro(
    PeriodoApi periodo,
    List<PeriodoApi> periodos,
  ) async {
    final historico = PeriodoApi(periodos.last.inicio, periodos.first.fim);
    final respostas = await Future.wait([
      _api.get('/analytics/financials', parametros: periodo.parametros),
      if (periodos.length > 1)
        _api.get('/analytics/financials', parametros: historico.parametros),
    ]);
    final dados = respostas.first;
    final diarios = dados.lista('daily');
    final quantidadeSemanas = semanasDoMes([
      for (final dia in diarios) dia.data('date').day,
    ]);
    final semanas = {
      for (final semana in dados.lista('weekly'))
        semana.inteiro('week'): semana,
    };
    return (
      mes: _mes(periodo, financeiro: diarios),
      passageirosPorSemana: [
        for (var semana = 1; semana <= quantidadeSemanas; semana++)
          semanas[semana]?.decimal('passengers') ?? 0,
      ],
      meses: [
        for (final mes in respostas.last.lista('monthly'))
          (
            rotulo: PeriodoApi.mes(
              mes.inteiro('year'),
              mes.inteiro('month'),
            ).rotulo,
            totalVendas: mes.decimal('sales'),
          ),
      ],
    );
  }

  static Future<List<Alerta>> alertas() async {
    final alertas = <Alerta>[];
    for (var pagina = 1; ; pagina++) {
      final resposta = await _api.get(
        '/alerts',
        parametros: {'page': '$pagina', 'page_size': '100'},
      );
      final itens = resposta.lista('items');
      alertas.addAll(itens.map(Alerta.daApi));
      if (itens.length < 100 ||
          alertas.length >= resposta.objeto('meta').inteiro('total')) {
        return alertas;
      }
    }
  }

  static DadosMes _mes(
    PeriodoApi periodo, {
    List<JsonApi> operacao = const [],
    String programadas = 'scheduled',
    String realizadas = 'completed',
    double km = 0,
    List<JsonApi> linhas = const [],
    List<JsonApi> faixas = const [],
    List<JsonApi> passageiros = const [],
    List<JsonApi> oferta = const [],
    List<JsonApi> financeiro = const [],
  }) {
    final horas = {
      for (final hora in oferta) hora.inteiro('hour'): hora.inteiro('trips'),
    };
    return DadosMes(
      id: PeriodoApi.dataIso(periodo.inicio),
      rotulo: periodo.rotulo,
      periodo: periodo.intervalo,
      nota: null,
      mes: periodo.inicio.month,
      diasOper: [for (final dia in operacao) dia.data('date').day],
      viagensProg: [for (final dia in operacao) dia.inteiro(programadas)],
      viagensReal: [for (final dia in operacao) dia.inteiro(realizadas)],
      kmTotal: km,
      linhas: [
        for (final linha in linhas)
          LinhaResumo(
            linha.texto('line_code'),
            linha.decimal('total_km'),
            linha.inteiro('completed_trips'),
          ),
      ],
      faixas: [
        for (final faixa in faixas)
          FaixaFcv(
            faixa.texto('label'),
            faixa.inteiro('scheduled'),
            faixa.inteiro('completed'),
          ),
      ],
      viagensPorHora: [
        if (horas.isNotEmpty)
          for (var indice = 0; indice < 24; indice++)
            horas[(indice + 4) % 24] ?? 0,
      ],
      diasPass: [for (final dia in passageiros) dia.data('date').day],
      catraca: [for (final dia in passageiros) dia.inteiro('fare_gate')],
      antecipados: [for (final dia in passageiros) dia.inteiro('prepaid')],
      naoPagantes: [for (final dia in passageiros) dia.inteiro('non_paying')],
      diasFin: [for (final dia in financeiro) dia.data('date').day],
      vendas: [for (final dia in financeiro) dia.decimal('sales')],
      utilizacao: [for (final dia in financeiro) dia.decimal('usage')],
      naoRealizadas: const [],
      naoTerminadas: const [],
      naoIniciadas: const [],
    );
  }
}
