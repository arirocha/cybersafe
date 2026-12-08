class Noticia {
  const Noticia({
    required this.id,
    required this.titulo,
    required this.resumo,
    required this.fonteUrl,
    required this.autor,
    required this.status,
    required this.criadoEm,
    this.publicadaEm,
    this.justificativa,
  });

  final int id;
  final String titulo;
  final String resumo;
  final String fonteUrl;
  final String autor;
  final String status;
  final String criadoEm;
  final String? publicadaEm;
  final String? justificativa;

  factory Noticia.fromJson(Map<String, dynamic> json) {
    return Noticia(
      id: json['id'] as int,
      titulo: json['titulo'] as String? ?? '',
      resumo: json['resumo'] as String? ?? '',
      fonteUrl: json['fonte_url'] as String? ?? '',
      autor: json['autor'] as String? ?? 'Usuário CyberSafe',
      status: json['status'] as String? ?? 'publicada',
      criadoEm: json['criado_em'] as String? ?? '',
      publicadaEm: json['publicada_em'] as String?,
      justificativa: json['justificativa'] as String?,
    );
  }
}
