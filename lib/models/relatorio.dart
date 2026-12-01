import 'dart:typed_data';

class TipoRelatorio {
  final String codigo;
  final String nome;
  final String descricao;
  const TipoRelatorio(this.codigo, this.nome, this.descricao);
}

class Relatorio {
  final String nome;
  final String periodo;
  final String geradoEm;
  final String formato;
  final String status;

  final Uint8List bytes;
  final String nomeArquivo;
  final String mime;

  const Relatorio({
    required this.nome,
    required this.periodo,
    required this.geradoEm,
    required this.formato,
    required this.status,
    required this.bytes,
    required this.nomeArquivo,
    required this.mime,
  });
}
