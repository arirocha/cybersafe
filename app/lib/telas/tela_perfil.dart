import 'package:flutter/material.dart';

import '../modelos/usuario.dart';

typedef AlterarNome = Future<String?> Function(String nome);
typedef AlterarSenha = Future<String?> Function(
  String senhaAtual,
  String novaSenha,
);
typedef ExcluirConta = Future<String?> Function();
typedef SairDaConta = Future<void> Function();

class TelaPerfil extends StatefulWidget {
  const TelaPerfil({
    super.key,
    required this.usuario,
    this.aoAlterarNome,
    this.aoAlterarSenha,
    this.aoExcluirConta,
    this.aoSair,
  });

  final Usuario usuario;
  final AlterarNome? aoAlterarNome;
  final AlterarSenha? aoAlterarSenha;
  final ExcluirConta? aoExcluirConta;
  final SairDaConta? aoSair;

  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  late final TextEditingController nome;
  late final TextEditingController email;
  late final TextEditingController senhaAtual;
  late final TextEditingController novaSenha;
  late final TextEditingController repetirSenha;

  bool processando = false;

  @override
  void initState() {
    super.initState();
    nome = TextEditingController(text: widget.usuario.nome);
    email = TextEditingController(text: widget.usuario.email);
    senhaAtual = TextEditingController();
    novaSenha = TextEditingController();
    repetirSenha = TextEditingController();
  }

  @override
  void dispose() {
    nome.dispose();
    email.dispose();
    senhaAtual.dispose();
    novaSenha.dispose();
    repetirSenha.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nomeExibido = nome.text.trim().isEmpty
        ? 'Usuário CyberSafe'
        : nome.text.trim();
    final inicial = nomeExibido.substring(0, 1).toUpperCase();

    return Scaffold(
      backgroundColor: _Cores.fundo,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 42, 24, 32),
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: _Cores.azul,
              child: Text(
                inicial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              nomeExibido,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.usuario.email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _Cores.textoSecundario,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 42),
            _campo(
              rotulo: 'NOME COMPLETO',
              controller: nome,
              hint: 'Ana Silva',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 22),
            _campo(
              rotulo: 'E-MAIL',
              controller: email,
              enabled: false,
              hint: widget.usuario.email,
            ),
            const SizedBox(height: 22),
            _campo(
              rotulo: 'SENHA ATUAL',
              controller: senhaAtual,
              hint: '••••••••',
              obscureText: true,
            ),
            const SizedBox(height: 22),
            _campo(
              rotulo: 'NOVA SENHA',
              controller: novaSenha,
              hint: 'Mín. 12 caracteres',
              obscureText: true,
            ),
            const SizedBox(height: 22),
            _campo(
              rotulo: 'REPETIR NOVA SENHA',
              controller: repetirSenha,
              hint: 'Repita a nova senha',
              obscureText: true,
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: processando ? null : _salvarAlteracoes,
                style: FilledButton.styleFrom(
                  backgroundColor: _Cores.azul,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: processando
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Salvar alterações',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: processando ? null : _confirmarSaida,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _Cores.vermelho,
                  side: const BorderSide(color: _Cores.vermelho),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text(
                  'Sair da conta',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campo({
    required String rotulo,
    required TextEditingController controller,
    required String hint,
    bool enabled = true,
    bool obscureText = false,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: const TextStyle(
            color: _Cores.textoSecundario,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: .2,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          enabled: enabled && !processando,
          obscureText: obscureText,
          onChanged: onChanged,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFAEB7C6), fontSize: 15),
            filled: true,
            fillColor: _Cores.cartao,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _Cores.borda),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: _Cores.azul),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _salvarAlteracoes() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final nomeNovo = nome.text.trim();
    final possuiAlteracaoSenha =
        senhaAtual.text.isNotEmpty ||
        novaSenha.text.isNotEmpty ||
        repetirSenha.text.isNotEmpty;

    if (nomeNovo.isEmpty) {
      _mostrarMensagem('Informe um nome válido.');
      return;
    }

    if (possuiAlteracaoSenha) {
      if (senhaAtual.text.isEmpty || novaSenha.text.isEmpty) {
        _mostrarMensagem('Preencha a senha atual e a nova senha.');
        return;
      }
      if (novaSenha.text.length < 8) {
        _mostrarMensagem('A nova senha deve ter pelo menos 8 caracteres.');
        return;
      }
      if (novaSenha.text != repetirSenha.text) {
        _mostrarMensagem('As senhas novas não coincidem.');
        return;
      }
    }

    setState(() => processando = true);
    try {
      final nomeMudou = nomeNovo != widget.usuario.nome.trim();
      if (nomeMudou && widget.aoAlterarNome != null) {
        final erro = await widget.aoAlterarNome!(nomeNovo);
        if (erro != null) throw Exception(erro);
      }

      if (possuiAlteracaoSenha && widget.aoAlterarSenha != null) {
        final erro = await widget.aoAlterarSenha!(
          senhaAtual.text,
          novaSenha.text,
        );
        if (erro != null) throw Exception(erro);
      }

      senhaAtual.clear();
      novaSenha.clear();
      repetirSenha.clear();
      if (!mounted) return;
      _mostrarMensagem('Alterações salvas com sucesso.');
    } catch (exception) {
      if (!mounted) return;
      _mostrarMensagem(exception.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => processando = false);
    }
  }

  Future<void> _confirmarSaida() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Sair da conta?', style: TextStyle(fontSize: 20)),
        content: const Text(
          'Você precisará entrar novamente para acessar o CyberSafe.',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sair', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );

    if (confirmou != true || !mounted) return;
    setState(() => processando = true);
    try {
      await widget.aoSair?.call();
    } finally {
      if (mounted) setState(() => processando = false);
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem, style: const TextStyle(fontSize: 15))),
    );
  }
}

abstract final class _Cores {
  static const fundo = Color(0xFF0F1117);
  static const cartao = Color(0xFF1E2430);
  static const borda = Color(0xFF2B3445);
  static const azul = Color(0xFF0066FF);
  static const vermelho = Color(0xFFFF5C70);
  static const textoSecundario = Color(0xFFAEB7C6);
}
