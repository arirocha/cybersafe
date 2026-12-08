import 'dart:convert';

import 'package:http/http.dart' as http;

import '../controladores/controlador_admin.dart';
import '../modelos/forum.dart';
import '../modelos/noticia.dart';

class AdminApi {
  AdminApi({http.Client? cliente, this.token})
    : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  String? token;

  static const enderecoBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  Future<List<ModuloAdmin>> listarModulos({String busca = ''}) async {
    final uri = Uri.parse('$enderecoBase/api/admin/modulos').replace(
      queryParameters: {if (busca.trim().isNotEmpty) 'busca': busca.trim()},
    );

    final resposta = await _cliente
        .get(uri, headers: _cabecalhos())
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final lista = dados['dados'] ?? dados['modulos'] ?? [];

    if (lista is! List) {
      throw const FormatException(
        'A API retornou uma lista de módulos inválida.',
      );
    }

    return lista
        .whereType<Map<String, dynamic>>()
        .map(ModuloAdmin.fromJson)
        .toList();
  }

  Future<List<Noticia>> listarNoticias({String status = 'pendente'}) async {
    final uri = Uri.parse('$enderecoBase/api/admin/noticias')
        .replace(queryParameters: {'status': status});

    final resposta = await _cliente
        .get(uri, headers: _cabecalhos())
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final lista = dados['dados'] ?? [];

    if (lista is! List) {
      throw const FormatException(
        'A API retornou uma lista de notícias inválida.',
      );
    }

    return lista
        .whereType<Map<String, dynamic>>()
        .map(Noticia.fromJson)
        .toList();
  }

  Future<List<ForumPublicacao>> listarForum({String busca = ''}) async {
    final uri = Uri.parse('$enderecoBase/api/admin/forum').replace(
      queryParameters: {if (busca.trim().isNotEmpty) 'busca': busca.trim()},
    );
    final resposta = await _cliente
        .get(uri, headers: _cabecalhos())
        .timeout(const Duration(seconds: 10));
    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final lista = dados['dados'] ?? [];
    if (lista is! List) {
      throw const FormatException(
        'A API retornou uma lista de publicações inválida.',
      );
    }
    return lista
        .whereType<Map<String, dynamic>>()
        .map(ForumPublicacao.fromJson)
        .toList();
  }

  Future<void> responderForum({
    required int publicacaoId,
    required String texto,
  }) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/admin/forum/$publicacaoId/respostas'),
          headers: _cabecalhos(),
          body: jsonEncode({'texto': texto}),
        )
        .timeout(const Duration(seconds: 10));
    _validarStatus(resposta, esperados: const {201});
  }

  Future<void> excluirPublicacaoForum(int publicacaoId) async {
    final resposta = await _cliente
        .delete(
          Uri.parse('$enderecoBase/api/admin/forum/$publicacaoId'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));
    _validarStatus(resposta, esperados: const {200, 204});
  }

  Future<void> bloquearUsuarioForum({
    required int usuarioId,
    required bool bloqueado,
    String? motivo,
  }) async {
    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/admin/usuarios/$usuarioId/bloqueio'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'bloqueado': bloqueado,
            if (motivo != null && motivo.trim().isNotEmpty)
              'motivo_bloqueio': motivo.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    _validarStatus(resposta, esperados: const {200});
  }

  Future<List<LicaoAdmin>> listarLicoes({required int moduloId}) async {
    final resposta = await _cliente
        .get(
          Uri.parse('$enderecoBase/api/admin/modulos/$moduloId/licoes'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final lista = dados['dados'] ?? dados['licoes'] ?? [];

    if (lista is! List) {
      throw const FormatException(
        'A API retornou uma lista de lições inválida.',
      );
    }

    return lista
        .whereType<Map<String, dynamic>>()
        .map(LicaoAdmin.fromJson)
        .toList();
  }

  Future<void> criarLicao({
    required int moduloId,
    required String titulo,
    required String conteudo,
  }) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/admin/modulos/$moduloId/licoes'),
          headers: _cabecalhos(),
          body: jsonEncode({'titulo': titulo, 'conteudo': conteudo}),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 201});
  }

  Future<void> editarLicao(LicaoAdmin licao) async {
    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/admin/licoes/${licao.id}'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'titulo': licao.titulo,
            'conteudo': licao.conteudo,
            'ativo': licao.ativo,
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
  }

  Future<void> excluirLicao(LicaoAdmin licao) async {
    final resposta = await _cliente
        .delete(
          Uri.parse('$enderecoBase/api/admin/licoes/${licao.id}'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 204});
  }

  Future<List<QuestaoAdmin>> listarQuestoes({required int moduloId}) async {
    final resposta = await _cliente
        .get(
          Uri.parse('$enderecoBase/api/admin/modulos/$moduloId/questoes'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
    final dados = _decodificarObjeto(resposta);
    final lista = dados['dados'] ?? [];
    if (lista is! List) {
      throw const FormatException(
        'A API retornou uma lista de questões inválida.',
      );
    }

    return lista
        .whereType<Map<String, dynamic>>()
        .map(QuestaoAdmin.fromJson)
        .toList();
  }

  Future<void> criarQuestao({
    required int moduloId,
    required String pergunta,
    required String explicacao,
    required List<AlternativaAdmin> alternativas,
  }) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/admin/modulos/$moduloId/questoes'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'pergunta': pergunta,
            'explicacao': explicacao,
            'alternativas': alternativas
                .map(
                  (alternativa) => {
                    'texto': alternativa.texto,
                    'correta': alternativa.correta,
                  },
                )
                .toList(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 201});
  }

  Future<void> editarQuestao(QuestaoAdmin questao) async {
    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/admin/questoes/${questao.id}'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'pergunta': questao.pergunta,
            'explicacao': questao.explicacao,
            'alternativas': questao.alternativas
                .map(
                  (alternativa) => {
                    'texto': alternativa.texto,
                    'correta': alternativa.correta,
                  },
                )
                .toList(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
  }

  Future<void> excluirQuestao(QuestaoAdmin questao) async {
    final resposta = await _cliente
        .delete(
          Uri.parse('$enderecoBase/api/admin/questoes/${questao.id}'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 204});
  }

  Future<void> editarModulo(ModuloAdmin modulo) async {
    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/admin/modulos/${modulo.id}'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'titulo': modulo.titulo,
            'subtitulo': modulo.subtitulo,
            'icone': modulo.icone,
            'cor_destaque': modulo.corDestaque,
            'ativo': modulo.ativo,
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
  }

  Future<void> excluirModulo(ModuloAdmin modulo) async {
    final resposta = await _cliente
        .delete(
          Uri.parse('$enderecoBase/api/admin/modulos/${modulo.id}'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 204});
  }

  Future<void> aprovarNoticia(Noticia noticia) async {
    await _moderarNoticia(noticia, status: 'publicada');
  }

  Future<void> rejeitarNoticia(Noticia noticia, {String? justificativa}) async {
    await _moderarNoticia(
      noticia,
      status: 'rejeitada',
      justificativa: justificativa ?? 'Rejeitada pelo administrador.',
    );
  }

  Future<void> excluirNoticia(Noticia noticia) async {
    final resposta = await _cliente
        .delete(
          Uri.parse('$enderecoBase/api/admin/noticias/${noticia.id}'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200, 204});
  }

  Future<void> _moderarNoticia(
    Noticia noticia, {
    required String status,
    String? justificativa,
  }) async {
    final resposta = await _cliente
        .patch(
          Uri.parse('$enderecoBase/api/admin/noticias/${noticia.id}'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'status': status,
            ...?(justificativa == null
                ? null
                : {'justificativa': justificativa}),
          }),
        )
        .timeout(const Duration(seconds: 10));

    _validarStatus(resposta, esperados: const {200});
  }

  Map<String, String> _cabecalhos() {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token!.trim().isNotEmpty)
        'Authorization': 'Bearer ${token!.trim()}',
    };
  }

  Map<String, dynamic> _decodificarObjeto(http.Response resposta) {
    final corpo = utf8.decode(resposta.bodyBytes);
    if (corpo.trim().isEmpty) return <String, dynamic>{};

    final dados = jsonDecode(corpo);
    if (dados is! Map<String, dynamic>) {
      throw const FormatException('A API retornou um formato inválido.');
    }

    return dados;
  }

  void _validarStatus(http.Response resposta, {required Set<int> esperados}) {
    if (esperados.contains(resposta.statusCode)) return;

    var mensagem = 'Não foi possível concluir a operação administrativa.';
    var veioDoServidor = false;

    try {
      final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (dados is Map<String, dynamic>) {
        final erro = dados['erro'];
        if (erro is Map<String, dynamic>) {
          final textoServidor = erro['mensagem']?.toString();
          if (textoServidor != null && textoServidor.isNotEmpty) {
            mensagem = textoServidor;
            veioDoServidor = true;
          }
        } else if (dados['mensagem'] != null) {
          mensagem = dados['mensagem'].toString();
        }
      }
    } catch (_) {}

    if (resposta.statusCode == 401 || resposta.statusCode == 403) {
      mensagem = 'Acesso administrativo não autorizado.';
    } else if (resposta.statusCode == 404 && !veioDoServidor) {
      mensagem = 'Registro administrativo não encontrado.';
    }

    throw Exception(mensagem);
  }
}
