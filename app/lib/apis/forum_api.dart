import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/forum.dart';

class ForumCurtidaResultado {
  const ForumCurtidaResultado({
    required this.curtidas,
    required this.curtidaPeloUsuario,
  });

  final int curtidas;
  final bool curtidaPeloUsuario;
}

class ForumApi {
  ForumApi({http.Client? cliente, this.token})
    : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  final String? token;

  static const enderecoBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  Future<List<ForumPublicacao>> listar({String busca = ''}) async {
    final uri = Uri.parse('$enderecoBase/api/forum').replace(
      queryParameters: {if (busca.trim().isNotEmpty) 'busca': busca.trim()},
    );
    final resposta = await _cliente
        .get(uri, headers: _cabecalhos())
        .timeout(const Duration(seconds: 10));
    _validar(resposta, esperado: 200);

    final dados = _decodificar(resposta);
    final lista = dados['dados'] as List<dynamic>? ?? [];
    return lista
        .map((item) => ForumPublicacao.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<ForumResposta>> listarRespostas(int publicacaoId) async {
    final resposta = await _cliente
        .get(
          Uri.parse('$enderecoBase/api/forum/$publicacaoId/respostas'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));
    _validar(resposta, esperado: 200);

    final dados = _decodificar(resposta);
    final lista = dados['dados'] as List<dynamic>? ?? [];
    return lista
        .map((item) => ForumResposta.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> criarPublicacao({
    required String titulo,
    required String texto,
    String? autorNome,
  }) async {
    await _enviar(
      metodo: 'post',
      url: '$enderecoBase/api/forum',
      corpo: {
        'titulo': titulo,
        'texto': texto,
        ...?(autorNome == null ? null : {'autor_nome': autorNome}),
      },
      statusEsperado: 201,
    );
  }

  Future<void> criarResposta({
    required int publicacaoId,
    required String texto,
    String? autorNome,
  }) async {
    await _enviar(
      metodo: 'post',
      url: '$enderecoBase/api/forum/$publicacaoId/respostas',
      corpo: {
        'texto': texto,
        ...?(autorNome == null ? null : {'autor_nome': autorNome}),
      },
      statusEsperado: 201,
    );
  }

  Future<ForumCurtidaResultado> alternarCurtida(int publicacaoId) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/forum/$publicacaoId/curtidas'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));
    _validar(resposta, esperado: 200);

    final dados = _decodificar(resposta);
    return ForumCurtidaResultado(
      curtidas: (dados['curtidas'] as num?)?.toInt() ?? 0,
      curtidaPeloUsuario: dados['curtida_pelo_usuario'] == true,
    );
  }

  Future<void> excluirPublicacao(int publicacaoId) async {
    await _enviar(
      metodo: 'delete',
      url: '$enderecoBase/api/forum/$publicacaoId',
      corpo: const {},
      statusEsperado: 200,
    );
  }

  Future<void> excluirResposta(int respostaId) async {
    await _enviar(
      metodo: 'delete',
      url: '$enderecoBase/api/forum/respostas/$respostaId',
      corpo: const {},
      statusEsperado: 200,
    );
  }

  Future<void> _enviar({
    required String metodo,
    required String url,
    required Map<String, dynamic> corpo,
    required int statusEsperado,
  }) async {
    final uri = Uri.parse(url);
    final cabecalhos = _cabecalhos();
    final resposta = switch (metodo) {
      'post' =>
        await _cliente
            .post(uri, headers: cabecalhos, body: jsonEncode(corpo))
            .timeout(const Duration(seconds: 10)),
      'delete' =>
        await _cliente
            .delete(uri, headers: cabecalhos)
            .timeout(const Duration(seconds: 10)),
      _ => throw UnsupportedError('Método não suportado'),
    };

    _validar(resposta, esperado: statusEsperado);
  }

  Map<String, dynamic> _decodificar(http.Response resposta) {
    final corpo = jsonDecode(utf8.decode(resposta.bodyBytes));
    return corpo is Map<String, dynamic> ? corpo : <String, dynamic>{};
  }

  void _validar(http.Response resposta, {required int esperado}) {
    if (resposta.statusCode == esperado) return;

    final dados = _decodificar(resposta);
    final erro = dados['erro'];
    final mensagem = erro is Map ? erro['mensagem']?.toString() : null;
    throw Exception(
      mensagem ??
          'Não foi possível concluir a operação (HTTP ${resposta.statusCode}).',
    );
  }

  Map<String, String> _cabecalhos() {
    return {
      'Content-Type': 'application/json',
      if (token != null && token!.trim().isNotEmpty)
        'Authorization': 'Bearer ${token!.trim()}',
    };
  }
}
