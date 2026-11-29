enum Gravidade {
  critico('Crítico', 'critical'),
  atencao('Atenção', 'attention'),
  baixo('Baixo', 'low');

  final String rotulo;
  final String codigo;
  const Gravidade(this.rotulo, this.codigo);
}

enum StatusAlerta {
  aberto('Aberto', 'open'),
  emAnalise('Em análise', 'in_review'),
  resolvido('Resolvido', 'resolved');

  final String rotulo;
  final String codigo;
  const StatusAlerta(this.rotulo, this.codigo);
}

class Alerta {
  final String id;
  final DateTime data;
  final String linha;
  final String tipo;
  final String descricao;
  final Gravidade gravidade;
  final StatusAlerta status;

  const Alerta({
    required this.id,
    required this.data,
    required this.linha,
    required this.tipo,
    required this.descricao,
    required this.gravidade,
    required this.status,
  });

  factory Alerta.daApi(Map<String, dynamic> dados) => Alerta(
    id: dados['id'] as String,
    data: DateTime.parse(dados['date'] as String),
    linha: dados['line_code'] as String? ?? 'Todas',
    tipo: dados['type'] as String,
    descricao: dados['description'] as String,
    gravidade: Gravidade.values.firstWhere(
      (g) => g.codigo == dados['severity'],
    ),
    status: StatusAlerta.values.firstWhere((s) => s.codigo == dados['status']),
  );
}
