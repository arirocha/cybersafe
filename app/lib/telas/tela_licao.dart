import 'package:flutter/material.dart';

import '../modelos/modulo_detalhado.dart';
import 'tela_questionario.dart';

class TelaLicao extends StatelessWidget {
  const TelaLicao({
    super.key,
    required this.modulo,
    required this.indiceLicao,
    this.token,
  });

  final ModuloDetalhado modulo;
  final int indiceLicao;
  final String? token;

  @override
  Widget build(BuildContext context) {
    final licao = modulo.licoes[indiceLicao];
    final totalLicoes = modulo.licoes.length;
    final numeroLicao = indiceLicao + 1;
    final progresso = numeroLicao / totalLicoes;
    final primeiraLicao = indiceLicao == 0;
    final ultimaLicao = indiceLicao == totalLicoes - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        title: Text(modulo.titulo, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Lição $numeroLicao de $totalLicoes',
                        style: const TextStyle(
                          color: Color(0xFFAEB7C6),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${(progresso * 100).round()}%',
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
                    value: progresso,
                    minHeight: 7,
                    backgroundColor: const Color(0xFF2B3445),
                    color: const Color(0xFF0066FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      licao.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        height: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E2430),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFF2B3445)),
                      ),
                      child: Text(
                        licao.conteudo,
                        style: const TextStyle(
                          color: Color(0xFFD8DEE9),
                          fontSize: 16,
                          height: 1.65,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: primeiraLicao
                          ? null
                          : () {
                              _abrirLicaoAnterior(context);
                            },
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Anterior'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (ultimaLicao) {
                          _abrirQuestionario(context);
                        } else {
                          _abrirProximaLicao(context);
                        }
                      },
                      icon: Icon(
                        ultimaLicao ? Icons.quiz_outlined : Icons.arrow_forward,
                      ),
                      label: Text(ultimaLicao ? 'Questionário' : 'Próxima'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _abrirLicaoAnterior(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TelaLicao(
          modulo: modulo,
          indiceLicao: indiceLicao - 1,
          token: token,
        ),
      ),
    );
  }

  void _abrirProximaLicao(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TelaLicao(
          modulo: modulo,
          indiceLicao: indiceLicao + 1,
          token: token,
        ),
      ),
    );
  }

  void _abrirQuestionario(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaQuestionario(
          idModulo: modulo.id,
          tituloModulo: modulo.titulo,
          token: token,
        ),
      ),
    );
  }
}
