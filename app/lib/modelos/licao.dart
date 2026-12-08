class Licao {
  const Licao({
    required this.id,
    required this.moduloId,
    required this.titulo,
    required this.conteudo,
    required this.ordem,
  });

  final int id;
  final int moduloId;
  final String titulo;
  final String conteudo;
  final int ordem;

  factory Licao.fromJson(Map<String, dynamic> json) {
    return Licao(
      id: json['id'] as int,
      moduloId: json['modulo_id'] as int,
      titulo: json['titulo'] as String? ?? '',
      conteudo: json['conteudo'] as String? ?? '',
      ordem: json['ordem'] as int? ?? 0,
    );
  }
}
