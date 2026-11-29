import 'package:flutter/material.dart';

import 'pages/alertas_operacionais.dart';
import 'pages/analise_passageiros.dart';
import 'pages/configuracoes.dart';
import 'pages/dashboard_geral.dart';
import 'pages/indicadores_financeiros.dart';
import 'pages/login.dart';
import 'pages/operacao_frota.dart';
import 'pages/relatorios_gerenciais.dart';
import 'services/api_semob.dart';
import 'services/tema_service.dart';
import 'widgets/app_theme.dart';
import 'widgets/navbar.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Troca o tema na hora quando o switch de Configurações muda.
    return ListenableBuilder(
      listenable: TemaService.instance,
      builder: (context, _) => MaterialApp(
        title: 'SEMOB-SCS',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: TemaService.instance.modo,
        home: const Entrada(),
      ),
    );
  }
}

/// Mostra o login primeiro; ao entrar, troca para o app principal.
class Entrada extends StatefulWidget {
  const Entrada({super.key});

  @override
  State<Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<Entrada> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SessaoSemob?>(
    valueListenable: ApiSemob.instance.sessao,
    builder: (context, sessao, _) =>
        sessao == null ? const LoginPage() : const HomeShell(),
  );
}

/// Junta a SideNavbar com a página escolhida.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _pagina = 0;

  // Índices iguais aos do navbar.dart
  Widget _conteudo() {
    switch (_pagina) {
      case 0:
        return const DashboardGeralPage();
      case 1:
        return const OperacaoFrotaPage();
      case 2:
        return const AnalisePassageirosPage();
      case 3:
        return const IndicadoresFinanceirosPage();
      case 4:
        return const AlertasOperacionaisPage();
      case 5:
        return const RelatoriosGerenciaisPage();
      case 6:
        return const ConfiguracoesPage();
      default:
        return const DashboardGeralPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 900;

    if (desktop) {
      return Scaffold(
        body: Row(
          children: [
            SideNavbar(
              indiceInicial: _pagina,
              onSelecionar: (i) => setState(() => _pagina = i),
              onSair: () => ApiSemob.instance.definirToken(null),
            ),
            Expanded(child: _conteudo()),
          ],
        ),
      );
    }

    // Mobile: navbar vira menu lateral (hambúrguer)
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF004B93),
        foregroundColor: Colors.white,
        title: const Text('SEMOB-SCS'),
      ),
      drawer: Drawer(
        child: SideNavbar(
          indiceInicial: _pagina,
          onSair: () => ApiSemob.instance.definirToken(null),
          onSelecionar: (i) {
            Navigator.pop(context);
            setState(() => _pagina = i);
          },
        ),
      ),
      body: _conteudo(),
    );
  }
}
