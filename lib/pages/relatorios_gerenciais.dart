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
        subtitle: 'Gere relatórios em PDF, Excel ou CSV e baixe na hora',
        children: [ConteudoAutenticado(child: _Relatorios())],
      );
}

class _Relatorios extends StatefulWidget {
  const _Relatorios();

  @override
  State<_Relatorios> createState() => _RelatoriosState();
}

class _RelatoriosState extends State<_Relatorios> {
  static const _formatosApi = {'PDF': 'pdf', 'Excel': 'xlsx', 'CSV': 'csv'};
  final _api = ApiSemob.instance;
  String _tipo = MockRelatorios.tipos.first.nome;
  String _frequenciaPeriodo = 'Mensal';
  String? _periodo;
  String _formato = MockRelatorios.formatos.first;
  bool _gerando = false;
  late final Future<List<PeriodoApi>> _periodos = _carregarPeriodos();
  late Future<List<JsonApi>> _recentes = _carregarRecentes();

  Future<List<PeriodoApi>> _carregarPeriodos() =>
      _api.periodosFiltraveis(const ['operations', 'passengers', 'financials']);

  Future<List<JsonApi>> _carregarRecentes() async =>
      (await _api.get('/reports', autenticado: true)).lista('items');

  void _mensagem(String texto, {String? caminho}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(texto),
      action: caminho == null
          ? null
          : SnackBarAction(
              label: 'Mostrar', onPressed: () => mostrarNaPasta(caminho)),
    ));
  }

  Future<void> _gerar(PeriodoApi periodo) async {
    if (_gerando) return;
    setState(() => _gerando = true);
    try {
      final tipo =
          MockRelatorios.tipos.firstWhere((tipo) => tipo.nome == _tipo);
      final relatorio = await _api.salvar('POST', '/reports', {
        ...periodo.parametros,
        'report_type': tipo.codigo,
        'format': _formatosApi[_formato],
      });
      if (!mounted) return;
      setState(() => _recentes = _carregarRecentes());
      if (relatorio.texto('status') == 'completed') {
        await _baixarNovamente(relatorio);
      }
    } catch (e) {
      if (mounted) setState(() => _recentes = _carregarRecentes());
      _mensagem('Não foi possível gerar o relatório: ${mensagemApi(e)}');
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  Future<void> _baixarNovamente(JsonApi relatorio) async {
    try {
      final nome = relatorio.texto('file_name').split(RegExp(r'[/\\]')).last;
      final bytes = await _api.baixarRelatorio(relatorio.texto('id'));
      if (!mounted) return;
      final destino = await salvarArquivo(
        nome: nome,
        bytes: bytes,
        mime:
            relatorio['content_type'] as String? ?? 'application/octet-stream',
      );
      _mensagem(
          destino == null ? 'Download iniciado: $nome' : 'Salvo em: $destino',
          caminho: destino);
    } catch (e) {
      _mensagem('Não foi possível baixar o arquivo: ${mensagemApi(e)}');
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
                            onPressed: _gerando ? null : () => _gerar(periodo),
                            icon: _gerando
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.download_outlined),
                            label: Text(_gerando
                                ? 'Gerando...'
                                : 'Gerar e baixar relatório'),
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
    final formato = _formatosApi.entries
        .firstWhere((f) => f.value == r.texto('format'))
        .key;
    final status = r.texto('status');
    return [
      Text(tipo.nome),
      Text(periodo.inicio.month == periodo.fim.month &&
              periodo.inicio.year == periodo.fim.year
          ? periodo.rotulo
          : periodo.intervalo),
      Text(fmtDataHora(r.data('created_at').toLocal())),
      Text(formato),
      if (status == 'completed')
        const Pilula('Concluído', AppColors.green)
      else
        Text(status),
      if (status == 'completed' && r['file_name'] != null)
        IconButton(
          tooltip: 'Baixar novamente',
          icon: const Icon(Icons.download_outlined, size: 20),
          onPressed: () => _baixarNovamente(r),
        )
      else
        const SizedBox.shrink(),
    ];
  }
}
