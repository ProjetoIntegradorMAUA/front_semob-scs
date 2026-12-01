class SecaoRelatorio {
  final String titulo;
  final List<String> colunas;
  final List<List<Object>> linhas;

  final List<double>? proporcoes;

  const SecaoRelatorio(this.titulo, this.colunas, this.linhas, {this.proporcoes});
}

class ConteudoRelatorio {
  final String titulo;
  final String periodo;
  final String geradoEm;
  final List<String> notas;
  final List<SecaoRelatorio> secoes;

  const ConteudoRelatorio({
    required this.titulo,
    required this.periodo,
    required this.geradoEm,
    required this.notas,
    required this.secoes,
  });
}
