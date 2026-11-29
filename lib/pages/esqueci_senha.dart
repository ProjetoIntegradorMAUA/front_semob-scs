import 'package:flutter/material.dart';
import 'package:navbar/widgets/campos_login.dart';

import '../services/api_semob.dart';
import 'redefinir_senha.dart';

class EsqueciSenhaPage extends StatefulWidget {
  final ApiSemob? api;

  const EsqueciSenhaPage({super.key, this.api});

  @override
  State<EsqueciSenhaPage> createState() => _EsqueciSenhaPageState();
}

class _EsqueciSenhaPageState extends State<EsqueciSenhaPage> {
  final _email = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando) return;
    final email = _email.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Informe o seu e-mail.')));
      return;
    }
    setState(() => _enviando = true);
    try {
      await (widget.api ?? ApiSemob.instance).solicitarRecuperacao(email);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RedefinirSenhaPage(email: email, api: widget.api),
        ),
      );
    } catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensagemApi(erro))));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CardFormulario(
      titulo: 'Esqueceu a senha?',
      subtitulo: 'Informe seu e-mail para receber um código de seis dígitos. Se a conta existir, a mensagem chegará em alguns instantes.',
      filhos: [
        CampoTexto(
          rotulo: 'E-mail',
          dica: 'seu@email.com',
          controller: _email,
          teclado: TextInputType.emailAddress,
          aoEnviar: _enviar,
        ),
        const SizedBox(height: 24),
        BotaoPrincipal(
          texto: _enviando ? 'Enviando…' : 'Enviar código',
          aoClicar: _enviar,
        ),
        const SizedBox(height: 16),
        LinkTexto(
          texto: 'Voltar para o login',
          aoClicar: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}
