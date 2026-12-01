import 'package:flutter/material.dart';
import 'package:navbar/widgets/campos_login.dart';

import '../services/api_semob.dart';
import '../widgets/app_theme.dart';
import 'esqueci_senha.dart';

class LoginPage extends StatefulWidget {
  final ApiSemob? api;

  const LoginPage({super.key, this.api});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final senhaController = TextEditingController();
  bool _entrando = false;

  @override
  void dispose() {
    emailController.dispose();
    senhaController.dispose();
    super.dispose();
  }

  Future<void> entrar() async {
    if (_entrando) return;
    if (emailController.text.isEmpty || senhaController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha o e-mail e a senha')),
      );
      return;
    }
    setState(() => _entrando = true);
    try {
      await (widget.api ?? ApiSemob.instance).entrar(
        emailController.text,
        senhaController.text,
      );
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensagemApi(erro))));
      }
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      body: Row(
        children: [
          if (desktop) const Expanded(flex: 55, child: _PainelVisualLogin()),
          Expanded(
            flex: 45,
            child: CardFormulario(
              titulo: 'Bem-vindo',
              subtitulo: 'Acesse o painel de operação de transporte',
              filhos: [
                CampoTexto(
                  rotulo: 'E-mail',
                  dica: 'seu@email.com',
                  controller: emailController,
                ),
                const SizedBox(height: 20),
                CampoTexto(
                  rotulo: 'Senha',
                  dica: 'Digite sua senha',
                  controller: senhaController,
                  senha: true,
                  aoEnviar: entrar,
                ),
                const SizedBox(height: 24),
                BotaoPrincipal(
                  texto: _entrando ? 'Entrando…' : 'Entrar',
                  aoClicar: entrar,
                ),
                const SizedBox(height: 16),
                LinkTexto(
                  texto: 'Esqueci minha senha',
                  aoClicar: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EsqueciSenhaPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PainelVisualLogin extends StatelessWidget {
  const _PainelVisualLogin();

  @override
  Widget build(BuildContext context) {
    final fundo = Theme.of(context).scaffoldBackgroundColor;

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.sidebarTop, AppColors.sidebarBottom],
            ),
          ),
        ),
        Align(
          child: FractionallySizedBox(
            widthFactor: 1,
            heightFactor: 0.92,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (limites) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.43),
                  Colors.white.withValues(alpha: 0.34),
                  Colors.transparent,
                ],
                stops: const [0, 0.14, 0.86, 1],
              ).createShader(limites),
              child: const Image(
                image: AssetImage('assets/images/bus.png'),
                fit: BoxFit.cover,
                alignment: Alignment(0.62, 0),
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [fundo.withValues(alpha: 0), fundo],
              stops: const [0.7, 1],
            ),
          ),
        ),
        const SafeArea(
          minimum: EdgeInsets.all(28),
          child: Align(
            alignment: Alignment.topLeft,
            child: Image(
              image: AssetImage('assets/images/brasao_sao_caetano.png'),
              width: 64,
              height: 70,
              fit: BoxFit.contain,
              semanticLabel: 'Brasão de São Caetano do Sul',
            ),
          ),
        ),
      ],
    );
  }
}
