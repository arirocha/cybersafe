import 'package:flutter/material.dart';

typedef CadastroCallback = Future<String?> Function({
  required String nome,
  required String email,
  required String senha,
});

class TelaCadastro extends StatefulWidget {
  const TelaCadastro({super.key, this.aoCadastrar, this.aoVoltar});

  final CadastroCallback? aoCadastrar;
  final VoidCallback? aoVoltar;

  @override
  State<TelaCadastro> createState() => _TelaCadastroState();
}

class _TelaCadastroState extends State<TelaCadastro> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacaoSenha = TextEditingController();

  bool _mostrarSenha = false;
  bool _mostrarConfirmacao = false;
  bool _carregando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    _confirmacaoSenha.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!(_formulario.currentState?.validate() ?? false)) return;

    if (widget.aoCadastrar == null) {
      setState(() => _erro = 'Cadastro ainda não conectado ao backend.');
      return;
    }

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final erro = await widget.aoCadastrar!(
        nome: _nome.text.trim(),
        email: _email.text.trim(),
        senha: _senha.text,
      );

      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = erro;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = exception.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _voltar() {
    if (_carregando) return;
    if (widget.aoVoltar != null) {
      widget.aoVoltar!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  bool _emailValido(String valor) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(valor);
  }

  void _limparErro() {
    if (_erro != null) setState(() => _erro = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Cores.fundo,
      body: SafeArea(
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(34, 20, 34, 32),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _carregando ? null : _voltar,
                  tooltip: 'Voltar',
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 30,
                    color: _Cores.textoSecundario,
                  ),
                  iconSize: 30,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 42,
                    minHeight: 42,
                  ),
                ),
              ),
              const SizedBox(height: 42),
              const Text(
                'Criar conta',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              _campoNome(),
              const SizedBox(height: 18),
              _campoEmail(),
              const SizedBox(height: 18),
              _campoSenha(),
              const SizedBox(height: 18),
              _campoConfirmacaoSenha(),
              if (_erro != null) ...[
                const SizedBox(height: 14),
                Text(
                  _erro!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _Cores.vermelho, fontSize: 12),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _carregando ? null : _cadastrar,
                  style: FilledButton.styleFrom(
                    backgroundColor: _Cores.azul,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: _carregando
                      ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Criar conta',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              const Text.rich(
                TextSpan(
                  text: 'Ao criar uma conta você concorda com os nossos ',
                  children: [
                    TextSpan(
                      text: 'Termos de\nuso.',
                      style: TextStyle(color: _Cores.azul),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _Cores.textoSecundario,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campoNome() {
    return _campoRotulado(
      rotulo: 'NOME COMPLETO',
      campo: TextFormField(
        controller: _nome,
        enabled: !_carregando,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _decoracao(hint: 'Ana Silva'),
        validator: (valor) {
          final nome = valor?.trim() ?? '';
          if (nome.isEmpty) return 'Informe seu nome completo.';
          if (nome.length < 2) return 'Informe um nome válido.';
          return null;
        },
        onChanged: (_) => _limparErro(),
      ),
    );
  }

  Widget _campoEmail() {
    return _campoRotulado(
      rotulo: 'E-MAIL',
      campo: TextFormField(
        controller: _email,
        enabled: !_carregando,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _decoracao(hint: 'seu@email.com'),
        validator: (valor) {
          final email = valor?.trim() ?? '';
          if (email.isEmpty) return 'Informe seu e-mail.';
          if (!_emailValido(email)) return 'Informe um e-mail válido.';
          return null;
        },
        onChanged: (_) => _limparErro(),
      ),
    );
  }

  Widget _campoSenha() {
    return _campoRotulado(
      rotulo: 'SENHA',
      campo: TextFormField(
        controller: _senha,
        enabled: !_carregando,
        obscureText: !_mostrarSenha,
        textInputAction: TextInputAction.next,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _decoracao(
          hint: '••••••••',
          sufixo: IconButton(
            onPressed: () => setState(() => _mostrarSenha = !_mostrarSenha),
            icon: Icon(
              _mostrarSenha
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _Cores.textoSecundario,
              size: 20,
            ),
          ),
        ),
        validator: (valor) {
          final senha = valor ?? '';
          if (senha.isEmpty) {
            return 'Informe sua senha.';
          }

          if (senha.length < 8) {
            return 'A senha deve ter pelo menos 8 caracteres.';
          }

          return null;
        },
        onChanged: (_) => _limparErro(),
      ),
    );
  }

  Widget _campoConfirmacaoSenha() {
    return _campoRotulado(
      rotulo: 'CONFIRMAR SENHA',
      campo: TextFormField(
        controller: _confirmacaoSenha,
        enabled: !_carregando,
        obscureText: !_mostrarConfirmacao,
        textInputAction: TextInputAction.done,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: _decoracao(
          hint: '••••••••',
          sufixo: IconButton(
            onPressed: () =>
                setState(() => _mostrarConfirmacao = !_mostrarConfirmacao),
            icon: Icon(
              _mostrarConfirmacao
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _Cores.textoSecundario,
              size: 20,
            ),
          ),
        ),
        validator: (valor) {
          if ((valor ?? '').isEmpty) return 'Confirme sua senha.';
          if (valor != _senha.text) return 'As senhas não coincidem.';
          return null;
        },
        onFieldSubmitted: (_) => _cadastrar(),
        onChanged: (_) => _limparErro(),
      ),
    );
  }

  Widget _campoRotulado({required String rotulo, required Widget campo}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: const TextStyle(
            color: _Cores.textoSecundario,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: .3,
          ),
        ),
        const SizedBox(height: 6),
        campo,
      ],
    );
  }

  InputDecoration _decoracao({required String hint, Widget? sufixo}) {
    return InputDecoration(
      hintText: hint,
      labelStyle: const TextStyle(
        color: _Cores.textoSecundario,
        fontSize: 11,
        fontWeight: FontWeight.bold,
      ),
      hintStyle: const TextStyle(color: Color(0xFF7F899A), fontSize: 13),
      suffixIcon: sufixo,
      filled: true,
      fillColor: _Cores.cartao,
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
      errorMaxLines: 2,
    );
  }
}

abstract final class _Cores {
  static const fundo = Color(0xFF0F1117);
  static const cartao = Color(0xFF253044);
  static const borda = Color(0xFF2B3445);
  static const azul = Color(0xFF0066FF);
  static const vermelho = Color(0xFFFF5C70);
  static const textoSecundario = Color(0xFFAEB7C6);
}
