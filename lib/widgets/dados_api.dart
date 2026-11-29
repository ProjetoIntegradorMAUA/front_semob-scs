import 'package:flutter/material.dart';

import '../models/periodo_api.dart';
import '../services/api_semob.dart';
import 'common.dart';

class EstadoDados extends StatelessWidget {
  final String mensagem;
  final bool carregando;

  const EstadoDados({
    super.key,
    required this.mensagem,
    this.carregando = false,
  });

  @override
  Widget build(BuildContext context) => SectionCard(
        title: mensagem,
        child: carregando
            ? const LinearProgressIndicator()
            : const SizedBox.shrink(),
      );
}

class PaginaPorMes<T> extends StatefulWidget {
  final String titulo;
  final String Function(String mes) subtitulo;
  final String? filtro;
  final List<String> series;
  final Future<T> Function(PeriodoApi periodo, List<PeriodoApi> periodos)
      consultar;
  final List<Widget> Function(T dados) conteudo;

  const PaginaPorMes({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.filtro,
    required this.series,
    required this.consultar,
    required this.conteudo,
  });

  @override
  State<PaginaPorMes<T>> createState() => _PaginaPorMesState<T>();
}

class _PaginaPorMesState<T> extends State<PaginaPorMes<T>> {
  late final Future<List<PeriodoApi>> _periodos =
      ApiSemob.instance.periodos(widget.series);
  PeriodoApi? _periodo;
  Future<T>? _dados;

  void _consultar(PeriodoApi periodo, List<PeriodoApi> periodos) {
    _periodo = periodo;
    _dados = widget.consultar(periodo, periodos);
  }

  Widget _pagina(String mes, List<Widget> conteudo) => PageScaffold(
        title: widget.titulo,
        subtitle: widget.subtitulo(mes),
        children: conteudo,
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<List<PeriodoApi>>(
        future: _periodos,
        builder: (context, resultado) {
          if (resultado.connectionState != ConnectionState.done) {
            return _pagina('', const [
              EstadoDados(mensagem: 'Carregando dados…', carregando: true)
            ]);
          }
          if (resultado.hasError) {
            return _pagina('', [
              EstadoDados(
                mensagem: mensagemApi(resultado.error),
              ),
            ]);
          }
          final periodos = resultado.requireData;
          if (periodos.isEmpty) {
            return _pagina(
                '', const [EstadoDados(mensagem: 'Nenhum período com dados.')]);
          }
          if (_periodo == null) _consultar(periodos.first, periodos);
          final periodo = _periodo!;
          final filtro = widget.filtro;
          return FutureBuilder<T>(
            future: _dados,
            builder: (context, consulta) {
              final List<Widget> conteudo;
              if (consulta.connectionState != ConnectionState.done) {
                conteudo = const [
                  EstadoDados(mensagem: 'Carregando dados…', carregando: true)
                ];
              } else if (consulta.hasError) {
                conteudo = [
                  EstadoDados(
                    mensagem: mensagemApi(consulta.error),
                  ),
                ];
              } else {
                conteudo = widget.conteudo(consulta.requireData);
              }
              return _pagina(periodo.rotulo, [
                if (filtro != null)
                  FiltroPeriodoCard(
                    titulo: filtro,
                    opcoes: [for (final item in periodos) item.rotulo],
                    inicial: periodo.rotulo,
                    descricao: 'Período exibido: ${periodo.intervalo}',
                    aoFiltrar: (rotulo) {
                      final escolhido =
                          periodos.firstWhere((item) => item.rotulo == rotulo);
                      if (escolhido != periodo) {
                        setState(() => _consultar(escolhido, periodos));
                      }
                    },
                  ),
                ...conteudo,
              ]);
            },
          );
        },
      );
}

class ConteudoAutenticado extends StatelessWidget {
  final Widget child;

  const ConteudoAutenticado({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SessaoSemob?>(
        valueListenable: ApiSemob.instance.sessao,
        builder: (context, sessao, _) => sessao == null
            ? const EstadoDados(
                mensagem: 'Entre com sua conta para acessar esta função.')
            : KeyedSubtree(key: ObjectKey(sessao), child: child),
      );
}
