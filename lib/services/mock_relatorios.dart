import '../models/relatorio.dart';
import 'dados_service.dart';

/// Opções da tela de relatórios.
class MockRelatorios {
  static const tipos = <TipoRelatorio>[
    TipoRelatorio('consolidated', 'Consolidado Mensal',
        'Resumo geral de operação, passageiros e financeiro'),
    TipoRelatorio('operations', 'Operação da Frota',
        'Viagens programadas x realizadas, km e FCV por linha'),
    TipoRelatorio('passengers', 'Análise de Passageiros',
        'Pagantes, não pagantes e passageiros por dia'),
    TipoRelatorio('financials', 'Indicadores Financeiros',
        'Vendas, utilização e crédito circulante por dia'),
    TipoRelatorio('alerts', 'Alertas Operacionais',
        'Ocorrências por gravidade, linha e status'),
  ];

  static List<String> get periodos => DadosService.rotulos;
  static const formatos = ['PDF', 'Excel', 'CSV'];
}
