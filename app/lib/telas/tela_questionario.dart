import 'package:flutter/material.dart';

import '../apis/modulos_api.dart';
import '../modelos/quiz.dart';
import 'tela_resultado.dart';

class TelaQuestionario extends StatefulWidget {
  const TelaQuestionario({
    super.key,
    required this.idModulo,
    required this.tituloModulo,
    this.token,
  });

  final int idModulo;
  final String tituloModulo;
  final String? token;

  @override
  State<TelaQuestionario> createState() => _TelaQuestionarioState();
}

class _TelaQuestionarioState extends State<TelaQuestionario> {
  late final ModulosApi api = ModulosApi(token: widget.token);

  Quiz? quiz;
  bool carregando = true;
  String? erro;

  int indiceQuestao = 0;
  final Map<int, int> respostasSelecionadas = {};

  @override
  void initState() {
    super.initState();
    carregarQuiz();
  }

  Future<void> carregarQuiz() async {
    try {
      final resultado = await api.obterQuiz(widget.idModulo);

      if (!mounted) {
        return;
      }

      setState(() {
        quiz = resultado;
        carregando = false;
      });
    } catch (exception) {
      if (!mounted) {
        return;
      }

      setState(() {
        erro = 'Não foi possível carregar o questionário.';
        carregando = false;
      });

      debugPrint('Erro ao carregar questionário: $exception');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        title: Text(widget.tituloModulo, overflow: TextOverflow.ellipsis),
      ),
      body: _construirConteudo(),
    );
  }

  Widget _construirConteudo() {
    if (carregando) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF0066FF)),
      );
    }

    if (erro != null) {
      return _construirErro();
    }

    if (quiz == null || quiz!.questoes.isEmpty) {
      return const Center(
        child: Text(
          'Este questionário não possui questões.',
          style: TextStyle(color: Color(0xFFAEB7C6)),
        ),
      );
    }

    final questao = quiz!.questoes[indiceQuestao];
    final totalQuestoes = quiz!.questoes.length;
    final numeroQuestao = indiceQuestao + 1;
    final alternativaSelecionada = respostasSelecionadas[questao.id];
    final ultimaQuestao = indiceQuestao == totalQuestoes - 1;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Questão $numeroQuestao de $totalQuestoes',
                      style: const TextStyle(
                        color: Color(0xFFAEB7C6),
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${((numeroQuestao / totalQuestoes) * 100).round()}%',
                      style: const TextStyle(
                        color: Color(0xFF0066FF),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: numeroQuestao / totalQuestoes,
                  minHeight: 7,
                  backgroundColor: const Color(0xFF2B3445),
                  color: const Color(0xFF0066FF),
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              children: [
                Text(
                  questao.pergunta,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 28),
                ...questao.alternativas.map((alternativa) {
                  final selecionada = alternativa.id == alternativaSelecionada;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _construirAlternativa(
                      texto: alternativa.texto,
                      selecionada: selecionada,
                      aoTocar: () {
                        setState(() {
                          respostasSelecionadas[questao.id] = alternativa.id;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Row(
              children: [
                if (indiceQuestao > 0)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _questaoAnterior,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Anterior'),
                    ),
                  ),
                if (indiceQuestao > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: alternativaSelecionada == null
                        ? null
                        : () {
                            if (ultimaQuestao) {
                              _finalizarQuestionario();
                            } else {
                              _proximaQuestao();
                            }
                          },
                    icon: Icon(
                      ultimaQuestao ? Icons.check : Icons.arrow_forward,
                    ),
                    label: Text(ultimaQuestao ? 'Finalizar' : 'Próxima'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirAlternativa({
    required String texto,
    required bool selecionada,
    required VoidCallback aoTocar,
  }) {
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: selecionada
              ? const Color(0xFF0066FF).withValues(alpha: 0.16)
              : const Color(0xFF1E2430),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selecionada
                ? const Color(0xFF0066FF)
                : const Color(0xFF2B3445),
            width: selecionada ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selecionada ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selecionada
                  ? const Color(0xFF0066FF)
                  : const Color(0xFFAEB7C6),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                texto,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: Color(0xFFFF5C70),
              size: 42,
            ),
            const SizedBox(height: 16),
            Text(
              erro!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFAEB7C6)),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: carregarQuiz,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  void _proximaQuestao() {
    setState(() {
      indiceQuestao++;
    });
  }

  void _questaoAnterior() {
    setState(() {
      indiceQuestao--;
    });
  }

  void _finalizarQuestionario() {
    // Registra o resultado no servidor sem bloquear a tela de resultado.
    api
        .enviarResultadoQuiz(widget.idModulo, respostasSelecionadas)
        .catchError((Object e) => debugPrint('Erro ao salvar resultado: $e'));

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TelaResultado(
          tituloModulo: widget.tituloModulo,
          quiz: quiz!,
          respostasSelecionadas: Map<int, int>.from(respostasSelecionadas),
        ),
      ),
    );
  }
}
