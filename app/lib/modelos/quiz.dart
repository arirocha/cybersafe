import 'questao.dart';

class Quiz {
  const Quiz({
    required this.moduloId,
    required this.quantidade,
    required this.questoes,
  });

  final int moduloId;
  final int quantidade;
  final List<Questao> questoes;

  factory Quiz.fromJson(Map<String, dynamic> json) {
    final dadosQuestoes = json['questoes'] as List<dynamic>? ?? [];

    return Quiz(
      moduloId: json['modulo_id'] as int,
      quantidade: json['quantidade'] as int? ?? dadosQuestoes.length,
      questoes: dadosQuestoes
          .map((item) => Questao.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
