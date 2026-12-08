import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/usuario.dart';

class AuthSessao {
  const AuthSessao({required this.token, required this.usuario});

  final String token;
  final Usuario usuario;

  factory AuthSessao.fromJson(Map<String, dynamic> json) {
    final dadosUsuario = json['usuario'] ?? json['user'] ?? json['utilizador'];
    final usuario = dadosUsuario is Map<String, dynamic>
        ? Usuario.fromJson(dadosUsuario)
        : Usuario.fromJson(json);

    final token = _stringValue(
      json['token'] ?? json['access_token'] ?? json['accessToken'],
    );

    if (token.isEmpty) {
      throw const FormatException('A API não retornou um token de acesso.');
    }

    return AuthSessao(token: token, usuario: usuario);
  }
}

class AuthApi {
  AuthApi({http.Client? cliente, this.token})
    : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  String? token;

  static const enderecoBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  bool get autenticado => token != null && token!.trim().isNotEmpty;

  Future<AuthSessao> entrar({
    required String email,
    required String senha,
  }) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/auth/login'),
          headers: _cabecalhoJson(),
          body: jsonEncode({'email': email.trim(), 'senha': senha}),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final sessao = AuthSessao.fromJson(_decodificarObjeto(resposta));
    token = sessao.token;
    return sessao;
  }

  Future<AuthSessao> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/auth/cadastro'),
          headers: _cabecalhoJson(),
          body: jsonEncode({
            'nome': nome.trim(),
            'email': email.trim(),
            'senha': senha,
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 201});
    final sessao = AuthSessao.fromJson(_decodificarObjeto(resposta));
    token = sessao.token;
    return sessao;
  }

  Future<void> solicitarRecuperacaoSenha({required String email}) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/auth/recuperar-senha'),
          headers: _cabecalhoJson(),
          body: jsonEncode({'email': email.trim()}),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 202});
  }

  Future<Usuario> obterUsuarioAtual() async {
    final resposta = await _cliente
        .get(
          Uri.parse('$enderecoBase/api/auth/me'),
          headers: _cabecalhoAutenticado(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final usuario = dados['usuario'] ?? dados['user'] ?? dados['dados'];

    if (usuario is Map<String, dynamic>) {
      return Usuario.fromJson(usuario);
    }

    return Usuario.fromJson(dados);
  }

  Future<Usuario> atualizarPerfil({String? nome, String? email}) async {
    final corpo = <String, dynamic>{
      if (nome != null) 'nome': nome.trim(),
      if (email != null) 'email': email.trim(),
    };

    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/auth/me'),
          headers: _cabecalhoAutenticado(),
          body: jsonEncode(corpo),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final usuario = dados['usuario'] ?? dados['user'] ?? dados['dados'];

    if (usuario is Map<String, dynamic>) {
      return Usuario.fromJson(usuario);
    }

    return Usuario.fromJson(dados);
  }

  Future<void> alterarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/auth/me/senha'),
          headers: _cabecalhoAutenticado(),
          body: jsonEncode({
            'senha_atual': senhaAtual,
            'nova_senha': novaSenha,
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 204});
  }

  Future<void> excluirConta() async {
    final resposta = await _cliente
        .delete(
          Uri.parse('$enderecoBase/api/auth/me'),
          headers: _cabecalhoAutenticado(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 204});
    token = null;
  }

  Future<void> sair() async {
    if (!autenticado) return;

    try {
      final resposta = await _cliente
          .post(
            Uri.parse('$enderecoBase/api/auth/logout'),
            headers: _cabecalhoAutenticado(),
          )
          .timeout(const Duration(seconds: 10));

      _validarStatus(resposta, esperados: const {200, 204});
    } finally {
      token = null;
    }
  }

  Map<String, String> _cabecalhoJson() {
    return const {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
  }

  Map<String, String> _cabecalhoAutenticado() {
    return {
      ..._cabecalhoJson(),
      if (autenticado) 'Authorization': 'Bearer ${token!.trim()}',
    };
  }

  Map<String, dynamic> _decodificarObjeto(http.Response resposta) {
    final corpo = utf8.decode(resposta.bodyBytes);
    if (corpo.trim().isEmpty) return <String, dynamic>{};

    final dados = jsonDecode(corpo);
    if (dados is! Map<String, dynamic>) {
      throw const FormatException('A API retornou um formato inválido.');
    }

    final aninhado = dados['dados'];
    if (aninhado is Map<String, dynamic> &&
        (aninhado.containsKey('token') ||
            aninhado.containsKey('access_token') ||
            aninhado.containsKey('usuario') ||
            aninhado.containsKey('user'))) {
      return {...dados, ...aninhado};
    }

    return dados;
  }

  void _validarStatus(http.Response resposta, {required Set<int> esperados}) {
    if (esperados.contains(resposta.statusCode)) return;

    String mensagem = 'Não foi possível concluir a operação.';
    try {
      final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (dados is Map<String, dynamic>) {
        final erro = dados['erro'];
        if (erro is Map<String, dynamic>) {
          mensagem = _stringValue(erro['mensagem']);
        } else if (dados['mensagem'] != null) {
          mensagem = _stringValue(dados['mensagem']);
        }
      }
    } catch (_) {
      // Mantém a mensagem genérica quando o servidor não retorna JSON.
    }

    if (resposta.statusCode == 401) {
      mensagem = 'E-mail ou senha inválidos.';
    } else if (resposta.statusCode == 409) {
      mensagem = 'Já existe uma conta com esses dados.';
    } else if (resposta.statusCode == 429) {
      mensagem = 'Muitas tentativas. Aguarde e tente novamente.';
    }

    throw Exception(mensagem);
  }
}

String _stringValue(Object? valor) {
  return valor?.toString().trim() ?? '';
}
