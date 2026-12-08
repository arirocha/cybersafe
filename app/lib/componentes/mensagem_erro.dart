import 'package:flutter/material.dart';

class MensagemErro extends StatelessWidget {
  const MensagemErro({
    super.key,
    required this.mensagem,
    required this.tentarNovamente,
  });

  final String mensagem;
  final VoidCallback tentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: Color(0xFFFF5C70),
            size: 36,
          ),
          const SizedBox(height: 12),
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFAEB7C6), fontSize: 16),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: tentarNovamente,
            child: const Text(
              'Tentar novamente',
              style: TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
