import 'package:flutter/material.dart';
import '../services/api_semob.dart';
import '../services/tema_service.dart';
import '../widgets/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/dados_api.dart';

class ConfiguracoesPage extends StatelessWidget {
  const ConfiguracoesPage({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
        title: 'Configurações',
        subtitle: 'Tema do sistema e dados do seu perfil',
        children: [ConteudoAutenticado(child: _Configuracoes())],
      );
}

class _Configuracoes extends StatefulWidget {
  const _Configuracoes();

  @override
  State<_Configuracoes> createState() => _ConfiguracoesState();
}

class _ConfiguracoesState extends State<_Configuracoes> {
  final _api = ApiSemob.instance;
  final _tema = TemaService.instance;

  final _nome = TextEditingController();
  String _nomeAtual = '';
  late final Future<void> _dados = _carregar();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirmacao = TextEditingController();

  bool _ocultar = true;
  bool _salvandoNome = false;
  bool _salvandoSenha = false;
  bool _salvandoTema = false;
  String? _erroNome;
  String? _erroSenha;

  @override
  void dispose() {
    _nome.dispose();
    _atual.dispose();
    _nova.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  void _aviso(String texto) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(texto)));

  Future<void> _carregar() async {
    final dados = await Future.wait([
      _api.get('/auth/me', autenticado: true),
      _api.get('/preferences/me', autenticado: true),
    ]);
    if (!mounted) return;
    _nomeAtual = dados[0].texto('nome');
    _nome.text = _nomeAtual;
    _tema.definirEscuro(dados[1].texto('theme') == 'dark');
  }

  Future<void> _salvarTema(bool escuro) async {
    if (_salvandoTema) return;
    setState(() => _salvandoTema = true);
    try {
      await _api.salvar(
          'PATCH', '/preferences/me', {'theme': escuro ? 'dark' : 'light'});
      if (mounted) _tema.definirEscuro(escuro);
    } catch (e) {
      if (mounted) _aviso(mensagemApi(e));
    } finally {
      if (mounted) setState(() => _salvandoTema = false);
    }
  }

  Future<void> _salvarNome() async {
    if (_salvandoNome) return;
    final nome = _nome.text.trim();
    if (nome.isEmpty) {
      setState(() => _erroNome = 'Informe um nome.');
      return;
    }
    if (nome.length < 3 || nome.length > 120) {
      setState(() => _erroNome = 'O nome deve ter de 3 a 120 caracteres.');
      return;
    }
    setState(() {
      _salvandoNome = true;
      _erroNome = null;
    });
    try {
      final perfil = await _api.salvar('PATCH', '/auth/me', {'nome': nome});
      if (!mounted) return;
      setState(() => _nomeAtual = perfil.texto('nome'));
      _aviso('Nome atualizado.');
    } catch (e) {
      if (mounted) setState(() => _erroNome = mensagemApi(e));
    } finally {
      if (mounted) setState(() => _salvandoNome = false);
    }
  }

  Future<void> _salvarSenha() async {
    if (_salvandoSenha) return;
    final atual = _atual.text;
    final nova = _nova.text;
    final confirmacao = _confirmacao.text;
    final erro = switch ((atual, nova, confirmacao)) {
      ('', _, _) => 'Informe a senha atual.',
      (_, _, _) when nova.length < 8 || nova.length > 128 =>
        'A nova senha deve ter de 8 a 128 caracteres.',
      (_, _, _) when nova == atual =>
        'A nova senha deve ser diferente da atual.',
      (_, _, _) when nova != confirmacao =>
        'A confirmação não confere com a nova senha.',
      _ => null,
    };
    setState(() => _erroSenha = erro);
    if (erro != null) return;
    setState(() => _salvandoSenha = true);
    try {
      await _api.alterarSenha(atual, nova, confirmacao);
      if (mounted) _aviso('Senha alterada. Entre novamente para continuar.');
    } catch (e) {
      if (mounted) setState(() => _erroSenha = mensagemApi(e));
    } finally {
      if (mounted) setState(() => _salvandoSenha = false);
    }
  }

  Widget _campoSenha(
      String rotulo, TextEditingController controller, Key chave) {
    return TextField(
      key: chave,
      controller: controller,
      obscureText: _ocultar,
      decoration: InputDecoration(
        labelText: rotulo,
        border: const OutlineInputBorder(),
        isDense: true,
        suffixIcon: IconButton(
          tooltip: _ocultar ? 'Mostrar senhas' : 'Ocultar senhas',
          icon: Icon(_ocultar
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _ocultar = !_ocultar),
        ),
      ),
    );
  }

  Widget _cardAparencia() => SectionCard(
        title: 'Aparência',
        child: ListenableBuilder(
          listenable: _tema,
          builder: (context, _) => Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                key: const Key('switch-tema'),
                contentPadding: EdgeInsets.zero,
                secondary: Icon(_tema.escuro
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined),
                title: const Text('Tema escuro'),
                subtitle: Text(_tema.escuro
                    ? 'Tema escuro ativado'
                    : 'Tema claro ativado'),
                value: _tema.escuro,
                onChanged: _salvandoTema ? null : _salvarTema,
              )),
        ),
      );

  Widget _cardPerfil(BuildContext context) => SectionCard(
        title: 'Perfil',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: 26,
              child: Text(
                  _nomeAtual.isEmpty ? '?' : _nomeAtual[0].toUpperCase(),
                  style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(_nomeAtual,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: context.cores.text)),
            ),
          ]),
          const SizedBox(height: 20),
          TextField(
            key: const Key('campo-nome'),
            controller: _nome,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _salvarNome(),
            decoration: InputDecoration(
              labelText: 'Nome',
              border: const OutlineInputBorder(),
              isDense: true,
              errorText: _erroNome,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton(
              key: const Key('botao-salvar-nome'),
              onPressed: _salvandoNome ? null : _salvarNome,
              child: const Text('Salvar nome'),
            ),
          ),
        ]),
      );

  Widget _cardSenha(BuildContext context) => SectionCard(
        title: 'Alterar senha',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _campoSenha('Senha atual', _atual, const Key('campo-senha-atual')),
          const SizedBox(height: 14),
          _campoSenha('Nova senha', _nova, const Key('campo-senha-nova')),
          const SizedBox(height: 14),
          _campoSenha('Confirmar nova senha', _confirmacao,
              const Key('campo-senha-confirmacao')),
          if (_erroSenha != null) ...[
            const SizedBox(height: 12),
            Text(_erroSenha!, style: const TextStyle(color: AppColors.red)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton(
              key: const Key('botao-alterar-senha'),
              onPressed: _salvandoSenha ? null : _salvarSenha,
              child: const Text('Alterar senha'),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _dados,
        builder: (context, resultado) {
          if (resultado.connectionState != ConnectionState.done) {
            return const EstadoDados(
                mensagem: 'Carregando configurações…', carregando: true);
          }
          if (resultado.hasError) {
            return EstadoDados(
              mensagem: mensagemApi(resultado.error),
            );
          }
          return SplitRow(
            mainFlex: 1,
            sideFlex: 1,
            main: Column(children: [
              _cardAparencia(),
              const SizedBox(height: 16),
              _cardPerfil(context),
            ]),
            side: _cardSenha(context),
          );
        },
      );
}
