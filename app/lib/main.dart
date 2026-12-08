import 'package:flutter/material.dart';

import 'apis/admin_api.dart';
import 'apis/auth_api.dart';
import 'controladores/controlador_admin.dart';
import 'controladores/controlador_auth.dart';
import 'telas/tela_admin.dart';
import 'telas/tela_cadastro.dart';
import 'telas/tela_login.dart';
import 'telas/tela_principal.dart';

/// Nome da rota da tela principal (módulos), usada para voltar até ela.
const rotaInicio = 'inicio';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CyberSafeApp());
}

class CyberSafeApp extends StatelessWidget {
  const CyberSafeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CyberSafe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F1117),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0066FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const TelaAutenticacao(),
    );
  }
}

class TelaAutenticacao extends StatefulWidget {
  const TelaAutenticacao({super.key});

  @override
  State<TelaAutenticacao> createState() => _TelaAutenticacaoState();
}

class _TelaAutenticacaoState extends State<TelaAutenticacao> {
  late final ControladorAuth _auth;

  @override
  void initState() {
    super.initState();
    _auth = ControladorAuth();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restaurarSessao());
  }

  Future<void> _restaurarSessao() async {
    final retomou = await _auth.restaurarSessao();
    if (retomou && mounted) await _abrirAplicacao();
  }

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  Future<void> _abrirAplicacao() async {
    if (!mounted || _auth.usuario == null) return;

    final usuario = _auth.usuario!;
    Widget destino;

    if (usuario.ehAdmin) {
      final apiAdmin = AdminApi(token: _auth.token);
      final apiPerfil = AuthApi(token: _auth.token);
      final controladorAdmin = ControladorAdmin(
        buscarModulos: ({required busca}) {
          return apiAdmin.listarModulos(busca: busca);
        },
        buscarNoticias: ({required status}) {
          return apiAdmin.listarNoticias(status: status);
        },
        buscarLicoes: ({required moduloId}) {
          return apiAdmin.listarLicoes(moduloId: moduloId);
        },
        criarLicao: ({required moduloId, required titulo, required conteudo}) {
          return apiAdmin.criarLicao(
            moduloId: moduloId,
            titulo: titulo,
            conteudo: conteudo,
          );
        },
        buscarQuestoes: ({required moduloId}) {
          return apiAdmin.listarQuestoes(moduloId: moduloId);
        },
        criarQuestao:
            ({
              required moduloId,
              required pergunta,
              required explicacao,
              required alternativas,
            }) {
              return apiAdmin.criarQuestao(
                moduloId: moduloId,
                pergunta: pergunta,
                explicacao: explicacao,
                alternativas: alternativas,
              );
            },
        editarQuestao: apiAdmin.editarQuestao,
        excluirQuestao: apiAdmin.excluirQuestao,
        editarModulo: apiAdmin.editarModulo,
        excluirModulo: apiAdmin.excluirModulo,
        editarLicao: apiAdmin.editarLicao,
        excluirLicao: apiAdmin.excluirLicao,
        aprovarNoticia: apiAdmin.aprovarNoticia,
        rejeitarNoticia: apiAdmin.rejeitarNoticia,
        excluirNoticia: apiAdmin.excluirNoticia,
      );
      destino = TelaAdmin(
        controlador: controladorAdmin,
        api: apiAdmin,
        usuario: usuario,
        aoAlterarNome: (nome) async {
          try {
            await apiPerfil.atualizarPerfil(nome: nome);
            return null;
          } catch (exception) {
            return _mensagemDoErro(exception);
          }
        },
        aoAlterarSenha: (senhaAtual, novaSenha) async {
          try {
            await apiPerfil.alterarSenha(
              senhaAtual: senhaAtual,
              novaSenha: novaSenha,
            );
            return null;
          } catch (exception) {
            return _mensagemDoErro(exception);
          }
        },
        aoExcluirConta: () async {
          try {
            await apiPerfil.excluirConta();
            _voltarParaLogin();
            return null;
          } catch (exception) {
            return _mensagemDoErro(exception);
          }
        },
        aoSair: () async {
          try {
            await apiPerfil.sair();
          } finally {
            _voltarParaLogin();
          }
        },
      );
    } else {
      final apiPerfil = AuthApi(token: _auth.token);
      destino = TelaPrincipal(
        usuario: usuario,
        token: _auth.token,
        aoAlterarNome: (nome) async {
          try {
            await apiPerfil.atualizarPerfil(nome: nome);
            return null;
          } catch (exception) {
            return _mensagemDoErro(exception);
          }
        },
        aoAlterarSenha: (senhaAtual, novaSenha) async {
          try {
            await apiPerfil.alterarSenha(
              senhaAtual: senhaAtual,
              novaSenha: novaSenha,
            );
            return null;
          } catch (exception) {
            return _mensagemDoErro(exception);
          }
        },
        aoExcluirConta: () async {
          try {
            await apiPerfil.excluirConta();
            _voltarParaLogin();
            return null;
          } catch (exception) {
            return _mensagemDoErro(exception);
          }
        },
        aoSair: () async {
          try {
            await apiPerfil.sair();
          } finally {
            _voltarParaLogin();
          }
        },
      );
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: rotaInicio),
        builder: (_) => destino,
      ),
    );
  }

  void _voltarParaLogin() {
    if (!mounted) return;
    _auth.limparSessaoLocal();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const TelaAutenticacao()),
      (_) => false,
    );
  }

  String _mensagemDoErro(Object exception) {
    return exception.toString().replaceFirst('Exception: ', '').trim();
  }

  Future<String?> _entrar({
    required String email,
    required String senha,
  }) async {
    final sucesso = await _auth.entrar(email: email, senha: senha);

    if (!sucesso || !mounted || _auth.usuario == null) {
      return _auth.erro ?? 'Não foi possível entrar na conta.';
    }

    await _abrirAplicacao();
    return null;
  }

  Future<String?> _cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final sucesso = await _auth.cadastrar(
      nome: nome,
      email: email,
      senha: senha,
    );

    if (!sucesso || !mounted || _auth.usuario == null) {
      return _auth.erro ?? 'Não foi possível criar a conta.';
    }

    await _abrirAplicacao();
    return null;
  }

  void _abrirCadastro() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaCadastro(
          aoCadastrar: _cadastrar,
          aoVoltar: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TelaLogin(
      aoEntrar: _entrar,
      aoCriarConta: _abrirCadastro,
      aoEsquecerSenha: (email) async {
        final sucesso = await _auth.recuperarSenha(email: email);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              sucesso
                  ? 'Instruções enviadas para o seu e-mail.'
                  : _auth.erro ?? 'Não foi possível recuperar a senha.',
            ),
          ),
        );
      },
    );
  }
}
