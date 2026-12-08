class ForumResposta {
  const ForumResposta({
    required this.id,
    required this.texto,
    required this.autorNome,
    required this.criadoEm,
    this.usuarioId,
  });

  final int id;
  final String texto;
  final String autorNome;
  final String criadoEm;
  final int? usuarioId;

  factory ForumResposta.fromJson(Map<String, dynamic> json) {
    return ForumResposta(
      id: (json['id'] as num?)?.toInt() ?? 0,
      texto: json['texto'] as String? ?? '',
      autorNome: json['autor_nome'] as String? ?? 'Usuário CyberSafe',
      criadoEm: json['criado_em'] as String? ?? '',
      usuarioId: (json['usuario_id'] as num?)?.toInt(),
    );
  }
}

class ForumPublicacao {
  const ForumPublicacao({
    required this.id,
    required this.titulo,
    required this.texto,
    required this.autorNome,
    required this.criadoEm,
    required this.curtidas,
    required this.respostas,
    this.respostaPreview,
    this.usuarioId,
    this.curtidaPeloUsuario = false,
    this.autorBloqueado = false,
  });

  final int id;
  final String titulo;
  final String texto;
  final String autorNome;
  final String criadoEm;
  final int curtidas;
  final int respostas;
  final ForumResposta? respostaPreview;
  final int? usuarioId;
  final bool curtidaPeloUsuario;
  final bool autorBloqueado;

  factory ForumPublicacao.fromJson(Map<String, dynamic> json) {
    final preview = json['resposta_preview'];
    return ForumPublicacao(
      id: (json['id'] as num?)?.toInt() ?? 0,
      titulo: json['titulo'] as String? ?? '',
      texto: json['texto'] as String? ?? '',
      autorNome: json['autor_nome'] as String? ?? 'Usuário CyberSafe',
      criadoEm: json['criado_em'] as String? ?? '',
      curtidas: (json['curtidas'] as num?)?.toInt() ?? 0,
      respostas: (json['respostas'] as num?)?.toInt() ?? 0,
      respostaPreview: preview is Map<String, dynamic>
          ? ForumResposta.fromJson(preview)
          : null,
      usuarioId: (json['usuario_id'] as num?)?.toInt(),
      curtidaPeloUsuario: _boolValue(json['curtida_pelo_usuario']),
      autorBloqueado: _boolValue(json['autor_bloqueado']),
    );
  }
}

bool _boolValue(Object? valor) {
  if (valor is bool) return valor;
  if (valor is num) return valor != 0;
  return valor?.toString().toLowerCase() == 'true';
}
