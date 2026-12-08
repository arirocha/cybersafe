import 'licao.dart';

class ModuloDetalhado {
  const ModuloDetalhado({
    required this.id,
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.dificuldade,
    required this.duracaoMinutos,
    required this.corDestaque,
    required this.ordem,
    required this.licoes,
  });

  final int id;
  final String icone;
  final String titulo;
  final String subtitulo;
  final String dificuldade;
  final int duracaoMinutos;
  final String corDestaque;
  final int ordem;
  final List<Licao> licoes;

  factory ModuloDetalhado.fromJson(Map<String, dynamic> json) {
    final dadosLicoes = json['licoes'] as List<dynamic>? ?? [];

    return ModuloDetalhado(
      id: json['id'] as int,
      icone: json['icone'] as String? ?? 'shield-check',
      titulo: json['titulo'] as String? ?? '',
      subtitulo: json['subtitulo'] as String? ?? '',
      dificuldade: json['dificuldade'] as String? ?? 'Iniciante',
      duracaoMinutos: json['duracao_minutos'] as int? ?? 0,
      corDestaque: json['cor_destaque'] as String? ?? '#0066FF',
      ordem: json['ordem'] as int? ?? 0,
      licoes: dadosLicoes
          .map((item) => Licao.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
