import 'package:flutter/material.dart';
import 'package:navbar/widgets/campos_login.dart';

class EsqueciSenhaPage extends StatelessWidget {
  const EsqueciSenhaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CardFormulario(
        titulo: 'Esqueceu a senha?',
        subtitulo: 'A recuperação por e-mail ainda não está disponível. Entre em contato com o administrador do sistema para recuperar o acesso.',
        filhos: [
          LinkTexto(
            texto: 'Voltar para o login',
            aoClicar: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
