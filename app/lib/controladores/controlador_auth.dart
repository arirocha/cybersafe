import 'package:flutter/foundation.dart';

import '../apis/auth_api.dart';
import '../modelos/usuario.dart';
import '../servicos/armazenamento_local.dart';

class ControladorAuth extends ChangeNotifier {
  ControladorAuth({AuthApi? api, ArmazenamentoLocal? armazenamento})
    : _api = api ?? AuthApi(),
      _armazenamento = armazenamento ?? ArmazenamentoLocal();

  final AuthApi _api;
  final ArmazenamentoLocal _armazenamento;

  AuthSessao? sessao;
  Usuario? usuario;
  bool carregando = false;
  String? erro;
  bool inicializado = false;

  bool get autenticado => sessao != null && usuario != null;
  String? get token => sessao?.token;

  Future<bool> entrar({required String email, required String senha}) async {
    return _executar(() async {
      final novaSessao = await _api.entrar(email: email, senha: senha);
      _definirSessao(novaSessao);
      return true;
    });
  }

  Future<bool> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    return _executar(() async {
      final novaSessao = await _api.cadastrar(
        nome: nome,
        email: email,
        senha: senha,
      );
      _definirSessao(novaSessao);
      return true;
    });
  }

  Future<bool> recuperarSenha({required String email}) async {
    return _executar(() async {
      await _api.solicitarRecuperacaoSenha(email: email);
      return true;
    });
  }

  /// Retoma a sessão salva no aparelho, se ainda for válida no servidor.
  Future<bool> restaurarSessao() async {
    try {
      final tokenSalvo = await _armazenamento.obterToken();
      if (tokenSalvo == null) {
        inicializado = true;
        notifyListeners();
        return false;
      }

      _api.token = tokenSalvo;
      final usuarioAtual = await _api.obterUsuarioAtual();
      sessao = AuthSessao(token: tokenSalvo, usuario: usuarioAtual);
      usuario = usuarioAtual;
      inicializado = true;
      notifyListeners();
      return true;
    } catch (_) {
      // Token expirado, revogado ou sem rede: volta para o login.
      await limparSessaoLocal();
      inicializado = true;
      notifyListeners();
      return false;
    }
  }

  /// Descarta a sessão em memória e a salva no aparelho.
  Future<void> limparSessaoLocal() async {
    _limparSessao();
    try {
      await _armazenamento.limparSessao();
    } catch (_) {}
  }

  Future<bool> carregarSessao() async {
    if (!_api.autenticado) {
      inicializado = true;
      notifyListeners();
      return false;
    }

    return _executar(
      () async {
        final usuarioAtual = await _api.obterUsuarioAtual();
        usuario = usuarioAtual;
        inicializado = true;
        notifyListeners();
        return true;
      },
      manterErroAnterior: false,
      aoFalhar: () {
        _limparSessao();
        inicializado = true;
      },
    );
  }

  Future<bool> atualizarPerfil({String? nome, String? email}) async {
    if (!autenticado) {
      _definirErro('É necessário entrar na conta para atualizar o perfil.');
      return false;
    }

    return _executar(() async {
      final usuarioAtualizado = await _api.atualizarPerfil(
        nome: nome,
        email: email,
      );
      usuario = usuarioAtualizado;
      return true;
    });
  }

  Future<bool> alterarSenha({
    required String senhaAtual,
    required String novaSenha,
  }) async {
    if (!autenticado) {
      _definirErro('É necessário entrar na conta para alterar a senha.');
      return false;
    }

    return _executar(() async {
      await _api.alterarSenha(senhaAtual: senhaAtual, novaSenha: novaSenha);
      return true;
    });
  }

  Future<bool> excluirConta() async {
    if (!autenticado) {
      _definirErro('É necessário entrar na conta para excluí-la.');
      return false;
    }

    return _executar(() async {
      await _api.excluirConta();
      _limparSessao();
      return true;
    });
  }

  Future<bool> sair() async {
    _iniciarCarregamento();

    try {
      await _api.sair();
      return true;
    } catch (exception) {
      _definirErro(_mensagemDoErro(exception));
      return false;
    } finally {
      _limparSessao();
      _finalizarCarregamento();
    }
  }

  void limparErro() {
    if (erro == null) return;
    erro = null;
    notifyListeners();
  }

  void _definirSessao(AuthSessao novaSessao) {
    sessao = novaSessao;
    usuario = novaSessao.usuario;
    _armazenamento
        .salvarSessao(token: novaSessao.token, usuario: novaSessao.usuario)
        .catchError((_) {});
    erro = null;
    inicializado = true;
    notifyListeners();
  }

  void _limparSessao() {
    sessao = null;
    usuario = null;
    _api.token = null;
    _armazenamento.limparSessao().catchError((_) {});
    notifyListeners();
  }

  Future<bool> _executar(
    Future<bool> Function() operacao, {
    bool manterErroAnterior = false,
    VoidCallback? aoFalhar,
  }) async {
    _iniciarCarregamento(manterErroAnterior: manterErroAnterior);

    try {
      return await operacao();
    } catch (exception) {
      aoFalhar?.call();
      _definirErro(_mensagemDoErro(exception), notificar: false);
      return false;
    } finally {
      _finalizarCarregamento();
    }
  }

  void _iniciarCarregamento({bool manterErroAnterior = false}) {
    carregando = true;
    if (!manterErroAnterior) erro = null;
    notifyListeners();
  }

  void _finalizarCarregamento() {
    carregando = false;
    notifyListeners();
  }

  void _definirErro(String mensagem, {bool notificar = true}) {
    erro = mensagem;
    if (notificar) notifyListeners();
  }

  String _mensagemDoErro(Object exception) {
    final mensagem = exception
        .toString()
        .replaceFirst('Exception: ', '')
        .trim();
    return mensagem.isEmpty
        ? 'Não foi possível concluir a operação.'
        : mensagem;
  }
}
