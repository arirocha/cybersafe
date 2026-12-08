import 'package:flutter/material.dart';

import '../main.dart' show rotaInicio;
import '../modelos/quiz.dart';
import '../modelos/questao.dart';

class TelaResultado extends StatelessWidget {
  const TelaResultado({
    super.key,
    required this.tituloModulo,
    required this.quiz,
    required this.respostasSelecionadas,
  });

  final String tituloModulo;
  final Quiz quiz;
  final Map<int, int> respostasSelecionadas;

  int _calcularAcertos() {
    var acertos = 0;

    for (final questao in quiz.questoes) {
      final idSelecionado = respostasSelecionadas[questao.id];

      final alternativaCorreta = questao.alternativas.firstWhere(
        (alternativa) => alternativa.correta,
      );

      if (idSelecionado == alternativaCorreta.id) {
        acertos++;
      }
    }

    return acertos;
  }

  String _mensagemResultado(int percentual) {
    if (percentual == 100) {
      return 'Perfeito!';
    }

    if (percentual >= 70) {
      return 'Bom esforço!';
    }

    return 'Continue praticando!';
  }

  @override
  Widget build(BuildContext context) {
    final total = quiz.questoes.length;
    final acertos = _calcularAcertos();
    final percentual = total == 0 ? 0 : ((acertos / total) * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Resultado'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        children: [
          _construirResumo(
            acertos: acertos,
            total: total,
            percentual: percentual,
          ),
          const SizedBox(height: 28),
          const Text(
            'Revisão das respostas',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          ...quiz.questoes.asMap().entries.map(
            (entrada) => _construirRevisao(
              numero: entrada.key + 1,
              questao: entrada.value,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context)
                  .popUntil((rota) => rota.settings.name == rotaInicio);
            },
            child: const Text('Voltar aos módulos'),
          ),
        ],
      ),
    );
  }

  Widget _construirResumo({
    required int acertos,
    required int total,
    required int percentual,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2430),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2B3445)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            color: Color(0xFFFFC107),
            size: 58,
          ),
          const SizedBox(height: 16),
          Text(
            _mensagemResultado(percentual),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Você acertou $acertos de $total questões.',
            style: const TextStyle(color: Color(0xFFAEB7C6), fontSize: 15),
          ),
          const SizedBox(height: 16),
          Text(
            '$percentual%',
            style: const TextStyle(
              color: Color(0xFF0066FF),
              fontSize: 42,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            tituloModulo,
            style: const TextStyle(color: Color(0xFFAEB7C6), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _construirRevisao({required int numero, required Questao questao}) {
    final idSelecionado = respostasSelecionadas[questao.id];

    final alternativaSelecionada = questao.alternativas.firstWhere(
      (alternativa) => alternativa.id == idSelecionado,
    );

    final alternativaCorreta = questao.alternativas.firstWhere(
      (alternativa) => alternativa.correta,
    );

    final acertou = alternativaSelecionada.id == alternativaCorreta.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2430),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: acertou ? const Color(0xFF4CD964) : const Color(0xFFFF5C70),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Questão $numero',
            style: TextStyle(
              color: acertou
                  ? const Color(0xFF4CD964)
                  : const Color(0xFFFF5C70),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            questao.pergunta,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sua resposta:',
            style: const TextStyle(color: Color(0xFFAEB7C6), fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            alternativaSelecionada.texto,
            style: TextStyle(
              color: acertou
                  ? const Color(0xFF4CD964)
                  : const Color(0xFFFF5C70),
              fontSize: 14,
            ),
          ),
          if (!acertou) ...[
            const SizedBox(height: 10),
            const Text(
              'Resposta correta:',
              style: TextStyle(color: Color(0xFFAEB7C6), fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              alternativaCorreta.texto,
              style: const TextStyle(color: Color(0xFF4CD964), fontSize: 14),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            questao.explicacao,
            style: const TextStyle(
              color: Color(0xFFAEB7C6),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
