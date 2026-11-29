import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:navbar/widgets/campos_login.dart';

import '../services/api_semob.dart';

class RedefinirSenhaPage extends StatefulWidget {
  final String email;
  final ApiSemob? api;

  const RedefinirSenhaPage({super.key, required this.email, this.api});

  @override
  State<RedefinirSenhaPage> createState() => _RedefinirSenhaPageState();
}

class _RedefinirSenhaPageState extends State<RedefinirSenhaPage> {
  final _codigo = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _salvando = false;

  @override
  void dispose() {
    _codigo.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    if (!RegExp(r'^\d{6}$').hasMatch(_codigo.text.trim())) {
      _aviso('O código deve ter seis dígitos.');
      return;
    }
    if (_senha.text.length < 8 || _senha.text.length > 128) {
      _aviso('A senha deve ter de 8 a 128 caracteres.');
      return;
    }
    if (_senha.text != _confirmacao.text) {
      _aviso('As senhas não são iguais.');
      return;
    }
    setState(() => _salvando = true);
    try {
      await (widget.api ?? ApiSemob.instance).confirmarRecuperacao(
        widget.email,
        _codigo.text,
        _senha.text,
        _confirmacao.text,
      );
      if (!mounted) return;
      Navigator.popUntil(context, (rota) => rota.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Senha alterada. Entre com a nova senha.'),
        ),
      );
    } catch (erro) {
      if (mounted) _aviso(mensagemApi(erro));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _aviso(String texto) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(texto)));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CardFormulario(
      titulo: 'Redefinir senha',
      subtitulo:
          'Digite o código enviado para ${widget.email}. Ele expira em dez minutos.',
      filhos: [
        CampoTexto(
          rotulo: 'Código',
          dica: '000000',
          controller: _codigo,
          teclado: TextInputType.number,
          limite: 6,
          formatadores: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 20),
        CampoTexto(
          rotulo: 'Nova senha',
          dica: 'Digite a nova senha',
          controller: _senha,
          senha: true,
        ),
        const SizedBox(height: 20),
        CampoTexto(
          rotulo: 'Confirmar nova senha',
          dica: 'Repita a nova senha',
          controller: _confirmacao,
          senha: true,
          aoEnviar: _salvar,
        ),
        const SizedBox(height: 24),
        BotaoPrincipal(
          texto: _salvando ? 'Salvando…' : 'Salvar nova senha',
          aoClicar: _salvar,
        ),
        const SizedBox(height: 16),
        LinkTexto(
          texto: 'Voltar para o login',
          aoClicar: () => Navigator.popUntil(context, (rota) => rota.isFirst),
        ),
      ],
    ),
  );
}
