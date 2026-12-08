import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/modulo.dart';
import '../modelos/modulo_detalhado.dart';
import '../modelos/quiz.dart';

class ModulosApi {
  ModulosApi({http.Client? cliente, this.token})
    : _cliente = cliente ?? http.Client();

  final http.Client _cliente;
  final String? token;

  static const enderecoBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  Future<List<Modulo>> listar({String busca = ''}) async {
    final uri = Uri.parse('$enderecoBase/api/modulos').replace(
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
        .map((item) => Modulo.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ModuloDetalhado> obterPorId(int idModulo) async {
    final uri = Uri.parse('$enderecoBase/api/modulos/$idModulo');

    final resposta = await _cliente
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode == 404) {
      throw Exception('Módulo não encontrado.');
    }

    if (resposta.statusCode != 200) {
      throw Exception('Erro HTTP ${resposta.statusCode}');
    }

    final dados =
        jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;

    return ModuloDetalhado.fromJson(dados);
  }

  Future<Quiz> obterQuiz(int idModulo) async {
    final uri = Uri.parse('$enderecoBase/api/modulos/$idModulo/quiz');

    final resposta = await _cliente
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode == 404) {
      throw Exception('Questionário não encontrado.');
    }

    if (resposta.statusCode != 200) {
      throw Exception('Erro HTTP ${resposta.statusCode}');
    }

    final dados =
        jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;

    return Quiz.fromJson(dados);
  }

  /// Envia as respostas marcadas; a correção e o progresso ficam no servidor.
  /// Sem token (usuário não autenticado) não faz nada.
  Future<void> enviarResultadoQuiz(
    int idModulo,
    Map<int, int> respostas,
  ) async {
    final tokenAtual = token?.trim();
    if (tokenAtual == null || tokenAtual.isEmpty) return;

    final resposta = await _cliente
        .post(
          Uri.parse('$enderecoBase/api/modulos/$idModulo/quiz/resultado'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $tokenAtual',
          },
          body: jsonEncode({
            'respostas': respostas.map((k, v) => MapEntry('$k', v)),
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode != 201) {
      throw Exception('Erro HTTP ${resposta.statusCode}');
    }
  }
}
