import 'dart:async';

import 'package:flutter/material.dart';
import '../models/periodo_api.dart';
import '../services/api_semob.dart';
import '../services/arquivos/salvar_arquivo.dart';
import '../services/formatadores.dart';
import '../services/mock_relatorios.dart';
import '../widgets/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/dados_api.dart';
import '../widgets/tabela.dart';

class RelatoriosGerenciaisPage extends StatelessWidget {
  const RelatoriosGerenciaisPage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
        title: 'Relatórios Gerenciais',
        subtitle: 'Gere relatórios em PDF ou Excel e baixe na hora',
        children: [ConteudoAutenticado(child: _Relatorios())],
      );
}

class _Relatorios extends StatefulWidget {
  const _Relatorios();

  @override
  State<_Relatorios> createState() => _RelatoriosState();
}

class _RelatoriosState extends State<_Relatorios> {
  static const _formatosApi = {'PDF': 'pdf', 'Excel': 'xlsx'};
  final _api = ApiSemob.instance;
  String _tipo = MockRelatorios.tipos.first.nome;
  String _frequenciaPeriodo = 'Mensal';
  String? _periodo;
  String _formato = MockRelatorios.formatos.first;
  String? _progressoRelatorio;
  OverlayEntry? _badgeDownload;
  Timer? _badgeTimer;
  late final Future<List<PeriodoApi>> _periodos = _carregarPeriodos();
  late Future<List<JsonApi>> _recentes = _carregarRecentes();

  @override
  void dispose() {
    _badgeTimer?.cancel();
    _badgeDownload?.remove();
    super.dispose();
  }

  void _mostrarBadgeDownload(String caminho) {
    _badgeTimer?.cancel();
    _badgeDownload?.remove();
    final nome = caminho.split(RegExp(r'[/\\]')).last;
    _badgeDownload = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: 16,
        right: 16,
        child: SafeArea(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 360,
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              decoration: BoxDecoration(
                color: Theme.of(overlayContext).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF16834A), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(children: [
                const Icon(Icons.check_circle, color: Color(0xFF16834A)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Download concluído',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => mostrarNaPasta(caminho),
                        icon: const Icon(Icons.folder_open, size: 16),
                        label: const Text('Abrir pasta'),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar notificação',
                  visualDensity: VisualDensity.compact,
                  onPressed: _fecharBadgeDownload,
                  icon: const Icon(Icons.close),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_badgeDownload!);
    _badgeTimer = Timer(const Duration(seconds: 8), _fecharBadgeDownload);
  }

  void _fecharBadgeDownload() {
    _badgeTimer?.cancel();
    _badgeDownload?.remove();
    _badgeDownload = null;
  }

  Future<List<PeriodoApi>> _carregarPeriodos() =>
      _api.periodosFiltraveis(const ['operations', 'passengers', 'financials']);

  Future<List<JsonApi>> _carregarRecentes() async =>
      (await _api.get('/reports', autenticado: true)).lista('items');

  void _mensagem(String texto, {bool sucesso = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 6),
      behavior: SnackBarBehavior.floating,
      content: Row(children: [
        Icon(
          sucesso ? Icons.check_circle_outline : Icons.error_outline,
          color: Colors.white,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(texto)),
      ]),
    ));
  }

  Future<void> _gerar(PeriodoApi periodo) async {
    if (_progressoRelatorio != null) return;
    setState(() => _progressoRelatorio = 'Gerando relatório…');
    try {
      final tipo =
          MockRelatorios.tipos.firstWhere((tipo) => tipo.nome == _tipo);
      final relatorio = await _api.salvar('POST', '/reports', {
        ...periodo.parametros,
        'report_type': tipo.codigo,
        'format': _formatosApi[_formato],
      });
      final pronto = await _aguardarArquivo(relatorio);
      if (mounted) {
        setState(() => _progressoRelatorio = 'Baixando relatório…');
      }
      await _baixar(pronto);
    } catch (e) {
      _mensagem('Não foi possível gerar o relatório: ${mensagemApi(e)}');
    } finally {
      if (mounted) {
        setState(() {
          _progressoRelatorio = null;
          _recentes = _carregarRecentes();
        });
      }
    }
  }

  Future<JsonApi> _aguardarArquivo(JsonApi relatorio) async {
    final id = Uri.encodeComponent(relatorio.texto('id'));
    var atual = relatorio;
    for (var tentativa = 0; tentativa <= 20; tentativa++) {
      final status = atual.texto('status');
      if (status == 'completed' && atual['file_name'] != null) return atual;
      if (status == 'failed') {
        throw const ErroApi('A geração do relatório falhou.');
      }
      if (tentativa == 20) break;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      atual = await _api.get('/reports/$id', autenticado: true);
    }
    throw const ErroApi('O relatório ainda não ficou disponível para baixar.');
  }

  Future<void> _baixar(JsonApi relatorio) async {
    try {
      final nome = relatorio.texto('file_name').split(RegExp(r'[/\\]')).last;
      final bytes = await _api.baixarRelatorio(relatorio.texto('id'));
      if (bytes.isEmpty) {
        throw const ErroApi('A API retornou um arquivo vazio.');
      }
      final destino = await salvarArquivo(
        nome: nome,
        bytes: bytes,
        mime: relatorio['content_type'] as String? ?? 'application/octet-stream',
      );
      if (!mounted) return;
      if (destino == null) {
        _mensagem('Download iniciado: $nome', sucesso: true);
      } else {
        _mostrarBadgeDownload(destino);
      }
    } catch (e) {
      _mensagem(e is ErroApi
          ? 'Não foi possível baixar o relatório: ${e.mensagem}'
          : 'Não foi possível salvar o relatório na pasta de downloads.');
    }
  }

  Widget _dropdown(String rotulo, String valor, List<String> itens,
      ValueChanged<String> aoMudar) {
    return DropdownButtonFormField<String>(
      key: ValueKey('$rotulo-$valor'),
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(
          labelText: rotulo, border: const OutlineInputBorder(), isDense: true),
      items: [
        for (final i in itens) DropdownMenuItem(value: i, child: Text(i))
      ],
      onChanged: (v) {
        if (v != null) aoMudar(v);
      },
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SplitRow(
            mainFlex: 1,
            sideFlex: 1,
            main: SectionCard(
              title: 'Criar novo relatório',
              child: FutureBuilder<List<PeriodoApi>>(
                future: _periodos,
                builder: (context, resultado) {
                  if (resultado.connectionState != ConnectionState.done) {
                    return const EstadoDados(
                        mensagem: 'Carregando períodos…', carregando: true);
                  }
                  if (resultado.hasError) {
                    return EstadoDados(
                      mensagem: mensagemApi(resultado.error),
                    );
                  }
                  final periodos = resultado.requireData;
                  if (periodos.isEmpty) {
                    return const Text('Nenhum período com dados.');
                  }
                  final opcoesPeriodo = periodos
                      .where((p) => p.frequencia == _frequenciaPeriodo)
                      .toList();
                  final periodo = opcoesPeriodo.firstWhere(
                    (p) => p.rotulo == _periodo,
                    orElse: () => opcoesPeriodo.first,
                  );
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _dropdown(
                            'Tipo de relatório',
                            _tipo,
                            [for (final t in MockRelatorios.tipos) t.nome],
                            (v) => setState(() => _tipo = v)),
                        const SizedBox(height: 14),
                        _dropdown(
                            'Frequência do período',
                            _frequenciaPeriodo,
                            const ['Semanal', 'Quinzenal', 'Mensal'],
                            (v) => setState(() {
                              _frequenciaPeriodo = v;
                              _periodo = null;
                            })),
                        const SizedBox(height: 14),
                        _dropdown(
                            'Período',
                            periodo.rotulo,
                            [for (final p in opcoesPeriodo) p.rotulo],
                            (v) => setState(() => _periodo = v)),
                        const SizedBox(height: 14),
                        Text('Formato do arquivo',
                            style: TextStyle(
                                fontSize: 12, color: context.cores.muted)),
                        const SizedBox(height: 6),
                        SegmentedButton<String>(
                          segments: [
                            for (final f in MockRelatorios.formatos)
                              ButtonSegment<String>(value: f, label: Text(f)),
                          ],
                          selected: {_formato},
                          onSelectionChanged: (s) =>
                              setState(() => _formato = s.first),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: FilledButton.icon(
                            key: const Key('botao-gerar-relatorio'),
                            onPressed: _progressoRelatorio == null
                                ? () => _gerar(periodo)
                                : null,
                            icon: _progressoRelatorio != null
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.download_outlined),
                            label: Text(_progressoRelatorio ??
                                'Gerar e baixar relatório'),
                          ),
                        ),
                      ]);
                },
              ),
            ),
            side: SectionCard(
              title: 'Tipos disponíveis',
              child: Column(children: [
                for (final t in MockRelatorios.tipos)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: t.nome == _tipo
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: t.nome == _tipo
                              ? AppColors.primary
                              : context.cores.border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _tipo = t.nome),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.nome,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(t.descricao,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: context.cores.muted)),
                            ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Relatórios recentes',
            child: FutureBuilder<List<JsonApi>>(
              future: _recentes,
              builder: (context, resultado) {
                if (resultado.connectionState != ConnectionState.done) {
                  return const EstadoDados(
                      mensagem: 'Carregando relatórios…', carregando: true);
                }
                if (resultado.hasError) {
                  return EstadoDados(
                    mensagem: mensagemApi(resultado.error),
                  );
                }
                return TabelaCheia(
                  vazio:
                      'Nenhum relatório gerado ainda. Gere o primeiro acima.',
                  colunas: const [
                    TabCol('Nome', flex: 4, largMin: 160),
                    TabCol('Período', flex: 4, largMin: 170),
                    TabCol('Gerado em', flex: 3, largMin: 130),
                    TabCol('Formato', flex: 2, largMin: 80),
                    TabCol('Status', flex: 2, largMin: 100),
                    TabCol('', flex: 1, direita: true, largMin: 56),
                  ],
                  linhas: [
                    for (final r in resultado.requireData) _linhaRelatorio(r)
                  ],
                );
              },
            ),
          ),
        ],
      );

  List<Widget> _linhaRelatorio(JsonApi r) {
    final tipo = MockRelatorios.tipos
        .firstWhere((tipo) => tipo.codigo == r.texto('report_type'));
    final periodo = PeriodoApi(r.data('start_date'), r.data('end_date'));
    final formatosExistentes = _formatosApi.entries
        .where((f) => f.value == r.texto('format'))
        .toList();
    final formato = formatosExistentes.isEmpty
        ? 'CSV (antigo)'
        : formatosExistentes.first.key;
    final status = r.texto('status');
    return [
      Text(tipo.nome),
      Text(periodo.inicio.month == periodo.fim.month &&
              periodo.inicio.year == periodo.fim.year
          ? periodo.rotulo
          : periodo.intervalo),
      Text(fmtDataHora(_dataEmGmtMenosTres(r.texto('created_at')))),
      Text(formato),
      if (status == 'completed')
        const Pilula('Concluído', AppColors.green)
      else
        Text(status),
      if (status == 'completed' && r['file_name'] != null)
        IconButton(
          tooltip: 'Baixar novamente',
          icon: const Icon(Icons.download_outlined, size: 20),
          onPressed: () => _baixar(r),
        )
      else
        const SizedBox.shrink(),
    ];
  }

  DateTime _dataEmGmtMenosTres(String valor) {
    // Datas sem fuso da API também representam UTC; não interpretar como hora local.
    final temFuso = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false)
        .hasMatch(valor);
    final utc = DateTime.parse(temFuso ? valor : '${valor}Z').toUtc();
    return utc.subtract(const Duration(hours: 3));
  }
}
