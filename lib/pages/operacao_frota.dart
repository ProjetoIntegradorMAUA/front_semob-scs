import 'package:flutter/material.dart';
import '../models/dados_mes.dart';
import '../services/dados_paineis_api.dart';
import '../services/formatadores.dart';
import '../widgets/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/dados_api.dart';
import '../widgets/tabela.dart';

class OperacaoFrotaPage extends StatelessWidget {
  const OperacaoFrotaPage({super.key});

  @override
  Widget build(BuildContext context) => PaginaPorMes<DadosMes>(
        titulo: 'Operação da Frota',
        subtitulo: (mes) =>
            'Viagens, quilometragem e cumprimento por linha${mes.isEmpty ? '' : ' · $mes'}',
        series: const ['operations'],
        filtro: 'Filtros',
        consultar: (periodo, _) => DadosPaineisApi.frota(periodo),
        conteudo: _conteudo,
      );

  List<Widget> _conteudo(DadosMes d) {
    if (d.diasOper.isEmpty) {
      return const [EstadoDados(mensagem: 'Nenhum dado para o período.')];
    }
    final top = d.linhasOrdenadas.take(8).toList();
    final naoRealizadasFaixas =
        d.faixas.fold<int>(0, (a, f) => a + f.programadas - f.realizadas);
    final progFaixas = d.faixas.fold<int>(0, (a, f) => a + f.programadas);
    final realFaixas = d.faixas.fold<int>(0, (a, f) => a + f.realizadas);

    return [
      KpiGrid(children: [
        KpiCard(
            icon: Icons.event_note_outlined,
            color: AppColors.teal,
            value: fmtInt(d.viagensProgramadas),
            label: 'Viagens programadas'),
        KpiCard(
            icon: Icons.directions_bus_outlined,
            color: AppColors.blue,
            value: fmtInt(d.viagensRealizadas),
            label: 'Viagens realizadas'),
        KpiCard(
            icon: Icons.cancel_outlined,
            color: AppColors.red,
            value: fmtInt(d.viagensNaoRealizadas),
            label: 'Não realizadas'),
        KpiCard(
            icon: Icons.speed,
            color: AppColors.green,
            value: fmtPct(d.fcv),
            label: 'Cumprimento (FCV)'),
      ]),
      SplitRow(
        mainFlex: 1,
        sideFlex: 1,
        main: BarChartCard(
          title: 'Viagens por linha (8 maiores)',
          labels: [for (final l in top) l.linha],
          values: [for (final l in top) l.viagens.toDouble()],
        ),
        side: LineChartCard(
          title: 'Viagens programadas x realizadas por dia',
          labels: [for (final dia in d.diasOper) doisDigitos(dia)],
          series: [
            LineSeries([for (final v in d.viagensProg) v.toDouble()],
                AppColors.orange, 'Programadas'),
            LineSeries([for (final v in d.viagensReal) v.toDouble()],
                AppColors.blue, 'Realizadas'),
          ],
        ),
      ),
      SectionCard(
        title: 'Cumprimento por faixa horária',
        child: TabelaCheia(
          colunas: const [
            TabCol('Faixa', flex: 3),
            TabCol('Programadas', flex: 2, direita: true),
            TabCol('Realizadas', flex: 2, direita: true),
            TabCol('Não realizadas', flex: 2, direita: true),
            TabCol('FCV', flex: 2, direita: true),
          ],
          linhas: [
            for (final f in d.faixas)
              [
                Text(f.nome),
                Text(fmtInt(f.programadas)),
                Text(fmtInt(f.realizadas)),
                Text(fmtInt(f.programadas - f.realizadas)),
                Text(f.programadas == 0 ? '—' : fmtPct(f.fcv)),
              ],
            [
              const Text('Total',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              Text(fmtInt(progFaixas),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(fmtInt(realFaixas),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(fmtInt(naoRealizadasFaixas),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(fmtPct(progFaixas == 0 ? 0 : realFaixas / progFaixas * 100),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ],
        ),
      ),
    ];
  }
}
