import 'package:flutter/material.dart';

import '../modelos/modulo.dart';

class CartaoModulo extends StatelessWidget {
  const CartaoModulo({super.key, required this.modulo, required this.aoTocar});

  final Modulo modulo;
  final VoidCallback aoTocar;

  Color _corDoModulo() {
    final valor = modulo.corDestaque.replaceFirst('#', '');
    final hexadecimal = valor.length == 6 ? 'FF$valor' : valor;

    return Color(int.tryParse(hexadecimal, radix: 16) ?? 0xFF0066FF);
  }

  IconData _iconeDoModulo(String valor) {
    switch (valor.trim().toLowerCase()) {
      case 'lock-keyhole':
      case 'lock':
      case 'senha':
      case 'password':
        return Icons.lock_outline;
      case 'mail-warning':
      case 'mail':
      case 'email':
        return Icons.mark_email_unread_outlined;
      case 'wifi':
      case 'rede':
      case 'network':
        return Icons.wifi;
      case 'bug':
      case 'malware':
      case 'virus':
        return Icons.bug_report_outlined;
      case 'eye':
      case 'privacy':
      case 'privacidade':
        return Icons.visibility_off_outlined;
      case 'shield-check':
      case 'shield':
      case 'seguranca':
      case 'segurança':
        return Icons.security_outlined;
      default:
        return Icons.shield_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cor = _corDoModulo();
    final icone = _iconeDoModulo(modulo.icone);

    return Card(
      color: const Color(0xFF1E2430),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF2B3445)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icone, color: cor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modulo.titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      modulo.subtitulo,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFAEB7C6),
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 14,
                          color: Color(0xFFAEB7C6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${modulo.duracaoMinutos} min',
                          style: const TextStyle(
                            color: Color(0xFFAEB7C6),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          modulo.dificuldade,
                          style: TextStyle(
                            color: cor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cor),
            ],
          ),
        ),
      ),
    );
  }
}
