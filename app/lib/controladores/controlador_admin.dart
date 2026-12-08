import 'package:flutter/foundation.dart';

import '../modelos/noticia.dart';

class ModuloAdmin {
  const ModuloAdmin({
    required this.id,
    required this.titulo,
    required this.questoes,
    required this.licoes,
    this.subtitulo = '',
    this.icone = 'shield-check',
    this.corDestaque = '#0066FF',
    this.ativo = true,
  });

  final int id;
  final String titulo;
  final int questoes;
  final int licoes;
  final String subtitulo;
  final String icone;
  final String corDestaque;
  final bool ativo;

  factory ModuloAdmin.fromJson(Map<String, dynamic> json) {
    return ModuloAdmin(
      id: _intValue(json['id']),
      titulo: _stringValue(json['titulo']),
      questoes: _intValue(json['questoes'] ?? json['quantidade_questoes']),
      licoes: _intValue(json['licoes'] ?? json['quantidade_licoes']),
      subtitulo: _stringValue(json['subtitulo'] ?? json['descricao']),
      icone: _stringValue(json['icone']).isEmpty
          ? 'shield-check'
          : _stringValue(json['icone']),
      corDestaque: _stringValue(json['cor_destaque']).isEmpty
          ? '#0066FF'
          : _stringValue(json['cor_destaque']),
      ativo: _boolValue(json['ativo'], padrao: true),
    );
  }
}

class LicaoAdmin {
  const LicaoAdmin({
    required this.id,
    required this.moduloId,
    required this.titulo,
    required this.conteudo,
    this.ativo = true,
  });

  final int id;
  final int moduloId;
  final String titulo;
  final String conteudo;
  final bool ativo;

  factory LicaoAdmin.fromJson(Map<String, dynamic> json) {
    return LicaoAdmin(
      id: _intValue(json['id']),
      moduloId: _intValue(json['modulo_id'] ?? json['moduloId']),
      titulo: _stringValue(json['titulo']),
      conteudo: _stringValue(json['conteudo'] ?? json['texto']),
      ativo: _boolValue(json['ativo'], padrao: true),
    );
  }
}

class AlternativaAdmin {
  const AlternativaAdmin({
    required this.id,
    required this.questaoId,
    required this.texto,
    required this.correta,
    required this.ordem,
  });

  final int id;
  final int questaoId;
  final String texto;
  final bool correta;
  final int ordem;

  factory AlternativaAdmin.fromJson(Map<String, dynamic> json) {
    return AlternativaAdmin(
      id: _intValue(json['id']),
      questaoId: _intValue(json['questao_id']),
      texto: _stringValue(json['texto']),
      correta: _boolValue(json['correta'], padrao: false),
      ordem: _intValue(json['ordem']),
    );
  }
}

class QuestaoAdmin {
  const QuestaoAdmin({
    required this.id,
    required this.moduloId,
    required this.pergunta,
    required this.explicacao,
    required this.ordem,
    required this.alternativas,
    this.ativo = true,
  });

  final int id;
  final int moduloId;
  final String pergunta;
  final String explicacao;
  final int ordem;
  final List<AlternativaAdmin> alternativas;
  final bool ativo;

  factory QuestaoAdmin.fromJson(Map<String, dynamic> json) {
    final dados = json['alternativas'] as List<dynamic>? ?? [];
    return QuestaoAdmin(
      id: _intValue(json['id']),
      moduloId: _intValue(json['modulo_id'] ?? json['moduloId']),
      pergunta: _stringValue(json['pergunta']),
      explicacao: _stringValue(json['explicacao']),
      ordem: _intValue(json['ordem']),
      ativo: _boolValue(json['ativo'], padrao: true),
      alternativas: dados
          .whereType<Map<String, dynamic>>()
          .map(AlternativaAdmin.fromJson)
          .toList(),
    );
  }
}

typedef BuscarModulosAdmin = Future<List<ModuloAdmin>> Function({
  required String busca,
});
typedef BuscarNoticiasAdmin = Future<List<Noticia>> Function({
  required String status,
});
typedef BuscarLicoesAdmin = Future<List<LicaoAdmin>> Function({
  required int moduloId,
});
typedef CriarLicaoAdmin = Future<void> Function({
  required int moduloId,
  required String titulo,
  required String conteudo,
});
typedef BuscarQuestoesAdmin = Future<List<QuestaoAdmin>> Function({
  required int moduloId,
});
typedef CriarQuestaoAdmin = Future<void> Function({
  required int moduloId,
  required String pergunta,
  required String explicacao,
  required List<AlternativaAdmin> alternativas,
});
typedef OperacaoQuestaoAdmin = Future<void> Function(QuestaoAdmin questao);
typedef OperacaoModuloAdmin = Future<void> Function(ModuloAdmin modulo);
typedef OperacaoLicaoAdmin = Future<void> Function(LicaoAdmin licao);
typedef OperacaoNoticiaAdmin = Future<void> Function(Noticia noticia);
typedef RejeitarNoticiaAdmin = Future<void> Function(
  Noticia noticia, {
  String? justificativa,
});

class ControladorAdmin extends ChangeNotifier {
  ControladorAdmin({
    this.buscarModulos,
    this.buscarNoticias,
    this.buscarLicoes,
    this.criarLicao,
    this.buscarQuestoes,
    this.criarQuestao,
    this.editarQuestao,
    this.excluirQuestao,
    this.editarModulo,
    this.excluirModulo,
    this.editarLicao,
    this.excluirLicao,
    this.aprovarNoticia,
    this.rejeitarNoticia,
    this.excluirNoticia,
  });

  final BuscarModulosAdmin? buscarModulos;
  final BuscarNoticiasAdmin? buscarNoticias;
  final BuscarLicoesAdmin? buscarLicoes;
  final CriarLicaoAdmin? criarLicao;
  final BuscarQuestoesAdmin? buscarQuestoes;
  final CriarQuestaoAdmin? criarQuestao;
  final OperacaoQuestaoAdmin? editarQuestao;
  final OperacaoQuestaoAdmin? excluirQuestao;
  final OperacaoModuloAdmin? editarModulo;
  final OperacaoModuloAdmin? excluirModulo;
  final OperacaoLicaoAdmin? editarLicao;
  final OperacaoLicaoAdmin? excluirLicao;
  final OperacaoNoticiaAdmin? aprovarNoticia;
  final RejeitarNoticiaAdmin? rejeitarNoticia;
  final OperacaoNoticiaAdmin? excluirNoticia;

  List<ModuloAdmin> modulos = [];
  List<Noticia> noticias = [];
  List<LicaoAdmin> licoes = [];
  List<QuestaoAdmin> questoes = [];
  String filtroNoticias = 'pendente';
  String buscaModulos = '';
  bool carregando = false;
  String? erro;

  int get quantidadeModulos => modulos.length;
  int get quantidadeLicoes =>
      modulos.fold(0, (total, modulo) => total + modulo.licoes);
  int get quantidadeQuestoes =>
      modulos.fold(0, (total, modulo) => total + modulo.questoes);

  int quantidadeNoticias(String status) {
    return noticias.where((noticia) => noticia.status == status).length;
  }

  Future<void> carregarModulos({String busca = ''}) async {
    buscaModulos = busca;
    if (buscarModulos == null) {
      _definirErro('A API administrativa de módulos ainda não foi conectada.');
      return;
    }

    await _executar(() async {
      modulos = await buscarModulos!(busca: busca);
    });
  }

  Future<void> carregarNoticias({String status = 'pendente'}) async {
    filtroNoticias = status;
    if (buscarNoticias == null) {
      _definirErro('A API administrativa de notícias ainda não foi conectada.');
      return;
    }

    await _executar(() async {
      noticias = await buscarNoticias!(status: 'todas');
    });
  }

  Future<void> carregarLicoes(int moduloId) async {
    if (buscarLicoes == null) {
      _definirErro('A API administrativa de lições ainda não foi conectada.');
      return;
    }

    await _executar(() async {
      licoes = await buscarLicoes!(moduloId: moduloId);
    });
  }

  Future<bool> adicionarLicao({
    required int moduloId,
    required String titulo,
    required String conteudo,
  }) async {
    if (criarLicao == null) {
      _definirErro('A criação de lições ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await criarLicao!(moduloId: moduloId, titulo: titulo, conteudo: conteudo);
      if (buscarLicoes != null) {
        licoes = await buscarLicoes!(moduloId: moduloId);
      }
      return true;
    });
  }

  Future<void> carregarQuestoes(int moduloId) async {
    if (buscarQuestoes == null) {
      _definirErro('A consulta de questões ainda não foi conectada à API.');
      return;
    }

    await _executar(() async {
      questoes = await buscarQuestoes!(moduloId: moduloId);
    });
  }

  Future<bool> adicionarQuestao({
    required int moduloId,
    required String pergunta,
    required String explicacao,
    required List<AlternativaAdmin> alternativas,
  }) async {
    if (criarQuestao == null) {
      _definirErro('A criação de questões ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await criarQuestao!(
        moduloId: moduloId,
        pergunta: pergunta,
        explicacao: explicacao,
        alternativas: alternativas,
      );
      if (buscarQuestoes != null) {
        questoes = await buscarQuestoes!(moduloId: moduloId);
      }
      return true;
    });
  }

  Future<bool> salvarEdicaoQuestao(QuestaoAdmin questao) async {
    if (editarQuestao == null) {
      _definirErro('A edição de questões ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await editarQuestao!(questao);
      final indice = questoes.indexWhere((item) => item.id == questao.id);
      if (indice >= 0) questoes[indice] = questao;
      return true;
    });
  }

  Future<bool> removerQuestao(QuestaoAdmin questao) async {
    if (excluirQuestao == null) {
      _definirErro('A exclusão de questões ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await excluirQuestao!(questao);
      questoes.removeWhere((item) => item.id == questao.id);
      return true;
    });
  }

  Future<bool> salvarEdicaoModulo(ModuloAdmin modulo) async {
    if (editarModulo == null) {
      _definirErro('A edição de módulos ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await editarModulo!(modulo);
      final indice = modulos.indexWhere((item) => item.id == modulo.id);
      if (indice >= 0) modulos[indice] = modulo;
      return true;
    });
  }

  Future<bool> removerModulo(ModuloAdmin modulo) async {
    if (excluirModulo == null) {
      _definirErro('A exclusão de módulos ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await excluirModulo!(modulo);
      modulos.removeWhere((item) => item.id == modulo.id);
      return true;
    });
  }

  Future<bool> salvarEdicaoLicao(LicaoAdmin licao) async {
    if (editarLicao == null) {
      _definirErro('A edição de lições ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await editarLicao!(licao);
      final indice = licoes.indexWhere((item) => item.id == licao.id);
      if (indice >= 0) licoes[indice] = licao;
      return true;
    });
  }

  Future<bool> removerLicao(LicaoAdmin licao) async {
    if (excluirLicao == null) {
      _definirErro('A exclusão de lições ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await excluirLicao!(licao);
      licoes.removeWhere((item) => item.id == licao.id);
      return true;
    });
  }

  Future<bool> aprovar(Noticia noticia) async {
    if (aprovarNoticia == null) {
      _definirErro('A aprovação de notícias ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await aprovarNoticia!(noticia);
      await carregarNoticias(status: filtroNoticias);
      return true;
    });
  }

  Future<bool> rejeitar(Noticia noticia, {String? justificativa}) async {
    if (rejeitarNoticia == null) {
      _definirErro('A rejeição de notícias ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await rejeitarNoticia!(noticia, justificativa: justificativa);
      await carregarNoticias(status: filtroNoticias);
      return true;
    });
  }

  Future<bool> removerNoticia(Noticia noticia) async {
    if (excluirNoticia == null) {
      _definirErro('A exclusão de notícias ainda não foi conectada à API.');
      return false;
    }

    return _executarComResultado(() async {
      await excluirNoticia!(noticia);
      noticias.removeWhere((item) => item.id == noticia.id);
      return true;
    });
  }

  void limparErro() {
    if (erro == null) return;
    erro = null;
    notifyListeners();
  }

  Future<void> _executar(Future<void> Function() operacao) async {
    _iniciarCarregamento();
    try {
      await operacao();
      erro = null;
    } catch (exception) {
      _definirErro(_mensagemDoErro(exception), notificar: false);
    } finally {
      carregando = false;
      notifyListeners();
    }
  }

  Future<bool> _executarComResultado(Future<bool> Function() operacao) async {
    _iniciarCarregamento();
    try {
      final resultado = await operacao();
      erro = null;
      return resultado;
    } catch (exception) {
      _definirErro(_mensagemDoErro(exception), notificar: false);
      return false;
    } finally {
      carregando = false;
      notifyListeners();
    }
  }

  void _iniciarCarregamento() {
    carregando = true;
    erro = null;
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

String _stringValue(Object? valor) {
  return valor?.toString().trim() ?? '';
}

int _intValue(Object? valor) {
  if (valor is int) return valor;
  if (valor is num) return valor.toInt();
  return int.tryParse(_stringValue(valor)) ?? 0;
}

bool _boolValue(Object? valor, {required bool padrao}) {
  if (valor is bool) return valor;
  if (valor is num) return valor != 0;

  final texto = _stringValue(valor).toLowerCase();
  if (texto == 'true' || texto == '1' || texto == 'sim') return true;
  if (texto == 'false' || texto == '0' || texto == 'nao' || texto == 'não') {
    return false;
  }
  return padrao;
}
