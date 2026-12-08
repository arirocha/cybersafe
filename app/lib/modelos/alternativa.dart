class Alternativa {
  const Alternativa({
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

  factory Alternativa.fromJson(Map<String, dynamic> json) {
    return Alternativa(
      id: json['id'] as int,
      questaoId: json['questao_id'] as int,
      texto: json['texto'] as String? ?? '',
      correta: json['correta'] == true || json['correta'] == 1,
      ordem: json['ordem'] as int? ?? 0,
    );
  }
}
