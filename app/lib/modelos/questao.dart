import 'alternativa.dart';

class Questao {
  const Questao({
    required this.id,
    required this.moduloId,
    required this.pergunta,
    required this.explicacao,
    required this.ordem,
    required this.alternativas,
  });

  final int id;
  final int moduloId;
  final String pergunta;
  final String explicacao;
  final int ordem;
  final List<Alternativa> alternativas;

  factory Questao.fromJson(Map<String, dynamic> json) {
    final dadosAlternativas = json['alternativas'] as List<dynamic>? ?? [];

    return Questao(
      id: json['id'] as int,
      moduloId: json['modulo_id'] as int,
      pergunta: json['pergunta'] as String? ?? '',
      explicacao: json['explicacao'] as String? ?? '',
      ordem: json['ordem'] as int? ?? 0,
      alternativas: dadosAlternativas
          .map((item) => Alternativa.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
