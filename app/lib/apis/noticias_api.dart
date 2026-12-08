import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/noticia.dart';

class NoticiasApi {
  NoticiasApi({http.Client? cliente, this.token})
    : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  String? token;

  static const enderecoBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  Future<List<Noticia>> listar({String busca = ''}) async {
    final uri = Uri.parse('$enderecoBase/api/noticias').replace(
      queryParameters: {if (busca.trim().isNotEmpty) 'busca': busca.trim()},
    );

    final resposta = await _cliente
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode != 200) {
      throw Exception('Erro HTTP ${resposta.statusCode}');
    }

    final dados =
        jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;

    final lista = dados['dados'] as List<dynamic>? ?? [];

    return lista
        .map((item) => Noticia.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> sugerir({
    required String titulo,
    required String resumo,
    required String fonteUrl,
    required bool anonima,
    String? autorNome,
  }) async {
    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/noticias'),
          headers: _cabecalhos(),
          body: jsonEncode({
            'titulo': titulo,
            'resumo': resumo,
            'fonte_url': fonteUrl,
            'anonima': anonima,
            if (autorNome != null && autorNome.trim().isNotEmpty)
              'autor_nome': autorNome.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode != 201) {
      final corpo = jsonDecode(utf8.decode(resposta.bodyBytes));

      final erro = corpo is Map<String, dynamic> ? corpo['erro'] : null;

      throw Exception(
        erro is Map ? erro['mensagem'] : 'Não foi possível enviar a sugestão.',
      );
    }
  }

  Future<List<Noticia>> listarMinhas() async {
    final resposta = await _cliente
        .get(
          Uri.parse('$enderecoBase/api/noticias/minhas'),
          headers: _cabecalhos(),
        )
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode != 200) {
      throw Exception('Não foi possível carregar suas sugestões.');
    }

    final dados =
        jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;
    final lista = dados['dados'] as List<dynamic>? ?? [];
    return lista
        .map((item) => Noticia.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Map<String, String> _cabecalhos() {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token!.trim().isNotEmpty)
        'Authorization': 'Bearer ${token!.trim()}',
    };
  }
}
