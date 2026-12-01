import 'dart:io';
import 'dart:typed_data';

Future<String?> salvarArquivo({
  required String nome,
  required Uint8List bytes,
  required String mime,
}) async {
  final casa = Platform.isWindows
      ? Platform.environment['USERPROFILE']
      : Platform.environment['HOME'];
  if (casa == null || casa.isEmpty) {
    throw UnsupportedError('Não foi possível achar a pasta Downloads.');
  }
  var caminhoDownloads = Platform.environment['XDG_DOWNLOAD_DIR']?.trim() ?? '';
  if (Platform.isLinux && caminhoDownloads.isEmpty) {
    try {
      final resultado = await Process.run('xdg-user-dir', ['DOWNLOAD']);
      final xdg = (resultado.stdout as String).trim();
      if (resultado.exitCode == 0 && xdg.isNotEmpty) caminhoDownloads = xdg;
    } on ProcessException {
    }
  }
  if (caminhoDownloads.isEmpty) {
    caminhoDownloads = '$casa${Platform.pathSeparator}Downloads';
  }
  final pasta = Directory(caminhoDownloads);
  await pasta.create(recursive: true);

  final arquivo = await _reservarArquivo(pasta.path, nome);
  try {
    await arquivo.writeAsBytes(bytes, flush: true);
  } on FileSystemException {
    try {
      await arquivo.delete();
    } on FileSystemException {
    }
    rethrow;
  }
  return arquivo.path;
}

Future<File> _reservarArquivo(String pasta, String nome) async {
  final sep = Platform.pathSeparator;
  final ponto = nome.lastIndexOf('.');
  final base = ponto > 0 ? nome.substring(0, ponto) : nome;
  final ext = ponto > 0 ? nome.substring(ponto) : '';
  var candidato = '$pasta$sep$nome';
  for (var copia = 1; ; copia++) {
    try {
      return await File(candidato).create(exclusive: true);
    } on PathExistsException {
      candidato = '$pasta$sep$base ($copia)$ext';
    }
  }
}

Future<void> mostrarNaPasta(String caminho) async {
  try {
    if (Platform.isWindows) {
      await Process.run('explorer.exe', ['/select,', caminho]);
    } else if (Platform.isMacOS) {
      await Process.run('open', ['-R', caminho]);
    } else if (Platform.isLinux) {
      final pasta = File(caminho).parent.path;
      await Process.run('xdg-open', [pasta]);
    }
  } catch (_) {
  }
}
