import 'package:flutter/material.dart';

typedef LoginCallback = Future<String?> Function({
  required String email,
  required String senha,
});

class TelaLogin extends StatefulWidget {
  const TelaLogin({
    super.key,
    this.aoEntrar,
    this.aoCriarConta,
    this.aoEsquecerSenha,
  });

  final LoginCallback? aoEntrar;
  final VoidCallback? aoCriarConta;
  final ValueChanged<String>? aoEsquecerSenha;

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _formulario = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();

  bool _mostrarSenha = false;
  bool _carregando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!(_formulario.currentState?.validate() ?? false)) return;

    if (widget.aoEntrar == null) {
      setState(() => _erro = 'Login ainda não conectado ao backend.');
      return;
    }

    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final erro = await widget.aoEntrar!(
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

  void _recuperarSenha() {
    final email = _email.text.trim();

    if (email.isEmpty || !_emailValido(email)) {
      setState(() => _erro = 'Digite seu e-mail para recuperar a senha.');
      return;
    }

    widget.aoEsquecerSenha?.call(email);
  }

  bool _emailValido(String valor) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(valor);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Cores.fundo,
      body: SafeArea(
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 70, 24, 32),
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 92,
                height: 84,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 18),
              const Text(
                'Bem-vindo de volta',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              _campoEmail(),
              const SizedBox(height: 20),
              _campoSenha(),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _carregando ? null : _recuperarSenha,
                  child: const Text(
                    'Esqueci minha senha',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ),
              if (_erro != null) ...[
                const SizedBox(height: 4),
                Text(
                  _erro!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _Cores.vermelho, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _carregando ? null : _entrar,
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
                          'Entrar',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Não tem uma conta?',
                    style: TextStyle(
                      color: _Cores.textoSecundario,
                      fontSize: 15,
                    ),
                  ),
                  TextButton(
                    onPressed: _carregando ? null : widget.aoCriarConta,
                    child: const Text(
                      'Criar conta',
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: _decoracao(hint: 'ana.silva@email.com'),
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
        textInputAction: TextInputAction.done,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: _decoracao(
          hint: '••••••••',
          sufixo: IconButton(
            onPressed: () => setState(() => _mostrarSenha = !_mostrarSenha),
            icon: Icon(
              _mostrarSenha
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _Cores.textoSecundario,
            ),
          ),
        ),
        validator: (valor) {
          if ((valor ?? '').isEmpty) return 'Informe sua senha.';
          if ((valor ?? '').length < 6) return 'Mínimo de 6 caracteres.';
          return null;
        },
        onFieldSubmitted: (_) => _entrar(),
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
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: .3,
          ),
        ),
        const SizedBox(height: 6),
        campo,
      ],
    );
  }

  void _limparErro() {
    if (_erro != null) setState(() => _erro = null);
  }

  InputDecoration _decoracao({required String hint, Widget? sufixo}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF7F899A), fontSize: 16),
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
