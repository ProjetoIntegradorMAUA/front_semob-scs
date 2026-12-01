class PeriodoApi {
  final DateTime inicio;
  final DateTime fim;
  final String? descricao;
  final String frequencia;

  const PeriodoApi(this.inicio, this.fim,
      {this.descricao, this.frequencia = 'Mensal'});

  PeriodoApi.mes(int ano, int mes)
      : this(DateTime(ano, mes), DateTime(ano, mes + 1, 0));

  static const _meses = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static String _dois(int numero) => numero.toString().padLeft(2, '0');

  static String dataIso(DateTime data) =>
      '${data.year}-${_dois(data.month)}-${_dois(data.day)}';

  String get rotulo => descricao ?? '${_meses[inicio.month - 1]}/${inicio.year}';

  String get intervalo => inicio.month == fim.month && inicio.year == fim.year
      ? '${_dois(inicio.day)} a ${_dois(fim.day)}/${_dois(fim.month)}'
      : '${dataIso(inicio)} a ${dataIso(fim)}';

  Map<String, String> get parametros => {
        'start_date': dataIso(inicio),
        'end_date': dataIso(fim),
      };
}
