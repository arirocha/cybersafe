import 'package:flutter/material.dart';

import '../apis/admin_api.dart';
import '../modelos/forum.dart';

class TelaAdminForum extends StatefulWidget {
  const TelaAdminForum({super.key, required this.api});

  final AdminApi api;

  @override
  State<TelaAdminForum> createState() => _TelaAdminForumState();
}

class _TelaAdminForumState extends State<TelaAdminForum> {
  static const fundo = Color(0xFF0F1117);
  static const cartao = Color(0xFF1E2430);
  static const borda = Color(0xFF2B3445);
  static const azul = Color(0xFF0066FF);
  static const secundario = Color(0xFFAEB7C6);
  static const vermelho = Color(0xFFFF5C70);

  final busca = TextEditingController();
  List<ForumPublicacao> publicacoes = [];
  bool carregando = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  @override
  void dispose() {
    busca.dispose();
    super.dispose();
  }

  Future<void> carregar() async {
    setState(() {
      carregando = true;
      erro = null;
    });
    try {
      final resultado = await widget.api.listarForum(busca: busca.text);
      if (!mounted) return;
      setState(() {
        publicacoes = resultado;
        carregando = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        carregando = false;
        erro = exception.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> responder(ForumPublicacao publicacao) async {
    final texto = TextEditingController();
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cartao,
        title: const Text(
          'Responder como administrador',
          style: TextStyle(fontSize: 20),
        ),
        content: TextField(
          controller: texto,
          autofocus: true,
          maxLines: 5,
          maxLength: 5000,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: const InputDecoration(
            hintText: 'Escreva a resposta...',
            hintStyle: TextStyle(fontSize: 16),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            onPressed: () async {
              if (texto.text.trim().isEmpty) return;
              try {
                await widget.api.responderForum(
                  publicacaoId: publicacao.id,
                  texto: texto.text.trim(),
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(true);
                }
              } catch (exception) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        exception.toString(),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Responder', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
    texto.dispose();
    if (resultado != true) return;

    await carregar();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Resposta publicada com sucesso.',
          style: TextStyle(fontSize: 15),
        ),
      ),
    );
  }

  Future<void> excluir(ForumPublicacao publicacao) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cartao,
        title: const Text(
          'Excluir publicação?',
          style: TextStyle(fontSize: 20),
        ),
        content: const Text(
          'A publicação e suas respostas serão removidas definitivamente.',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: vermelho),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
    if (confirmou != true) return;
    try {
      await widget.api.excluirPublicacaoForum(publicacao.id);
      if (!mounted) return;
      setState(
        () => publicacoes.removeWhere((item) => item.id == publicacao.id),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Publicação excluída com sucesso.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
    } catch (exception) {
      if (mounted) _mostrarErro(exception);
    }
  }

  Future<void> bloquear(ForumPublicacao publicacao) async {
    final usuarioId = publicacao.usuarioId;
    if (usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esta publicação antiga não possui usuário vinculado.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
      return;
    }
    final motivo = TextEditingController();
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cartao,
        title: const Text('Bloquear autor?', style: TextStyle(fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'O usuário continuará podendo entrar no aplicativo, mas não poderá publicar ou responder no fórum.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: motivo,
              maxLength: 500,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: const InputDecoration(
                labelText: 'Motivo do bloqueio',
                labelStyle: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: vermelho),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Bloquear', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
    final motivoTexto = motivo.text.trim();
    motivo.dispose();
    if (confirmar != true) return;
    try {
      await widget.api.bloquearUsuarioForum(
        usuarioId: usuarioId,
        bloqueado: true,
        motivo: motivoTexto,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Usuário bloqueado para participar do fórum.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
      await carregar();
    } catch (exception) {
      if (mounted) _mostrarErro(exception);
    }
  }

  Future<void> desbloquear(ForumPublicacao publicacao) async {
    final usuarioId = publicacao.usuarioId;
    if (usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Esta publicação antiga não possui usuário vinculado.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
      return;
    }
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cartao,
        title: const Text('Desbloquear autor?', style: TextStyle(fontSize: 20)),
        content: Text(
          '${publicacao.autorNome} poderá voltar a publicar e responder no fórum.',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: azul),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Desbloquear', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await widget.api.bloquearUsuarioForum(
        usuarioId: usuarioId,
        bloqueado: false,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Usuário desbloqueado. Ele já pode participar do fórum.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
      await carregar();
    } catch (exception) {
      if (mounted) _mostrarErro(exception);
    }
  }

  void _mostrarErro(Object exception) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          exception.toString().replaceFirst('Exception: ', ''),
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundo,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: carregar,
          color: azul,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            children: [
              const Text(
                'Fórum',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'MODERAÇÃO DA COMUNIDADE',
                style: TextStyle(
                  color: azul,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: busca,
                onSubmitted: (_) => carregar(),
                style: const TextStyle(color: Colors.white, fontSize: 17),
                decoration: InputDecoration(
                  hintText: 'Pesquisar publicações...',
                  hintStyle: const TextStyle(color: secundario, fontSize: 17),
                  prefixIcon: const Icon(Icons.search, color: secundario),
                  suffixIcon: IconButton(
                    onPressed: carregar,
                    icon: const Icon(Icons.arrow_forward, color: azul),
                  ),
                  filled: true,
                  fillColor: cartao,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (carregando)
                const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(child: CircularProgressIndicator(color: azul)),
                )
              else if (erro != null)
                Column(
                  children: [
                    Text(
                      erro!,
                      style: const TextStyle(color: secundario, fontSize: 16),
                    ),
                    TextButton(
                      onPressed: carregar,
                      child: const Text(
                        'Tentar novamente',
                        style: TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                )
              else if (publicacoes.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      'Nenhuma publicação encontrada.',
                      style: TextStyle(color: secundario, fontSize: 16),
                    ),
                  ),
                )
              else
                ...publicacoes.map(_cartao),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartao(ForumPublicacao publicacao) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 15, 10, 12),
      decoration: BoxDecoration(
        color: cartao,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  publicacao.autorNome,
                  style: const TextStyle(
                    color: azul,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (publicacao.autorBloqueado)
                const Text(
                  'BLOQUEADO',
                  style: TextStyle(
                    color: vermelho,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            publicacao.titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            publicacao.texto,
            style: const TextStyle(
              color: secundario,
              fontSize: 16,
              height: 1.35,
            ),
          ),
          if (publicacao.respostaPreview != null) ...[
            const SizedBox(height: 10),
            Text(
              'Resposta: ${publicacao.respostaPreview!.texto}',
              style: const TextStyle(
                color: secundario,
                fontSize: 16,
                height: 1.3,
              ),
            ),
          ],
          const Divider(color: borda, height: 22),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: () => responder(publicacao),
                icon: const Icon(Icons.reply_outlined, size: 18),
                label: const Text('Responder', style: TextStyle(fontSize: 15)),
              ),
              TextButton.icon(
                onPressed: () => excluir(publicacao),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Excluir', style: TextStyle(fontSize: 15)),
                style: TextButton.styleFrom(foregroundColor: vermelho),
              ),
              if (!publicacao.autorBloqueado)
                TextButton.icon(
                  onPressed: () => bloquear(publicacao),
                  icon: const Icon(Icons.block_outlined, size: 18),
                  label: const Text('Bloquear', style: TextStyle(fontSize: 15)),
                  style: TextButton.styleFrom(foregroundColor: vermelho),
                )
              else
                TextButton.icon(
                  onPressed: () => desbloquear(publicacao),
                  icon: const Icon(Icons.lock_open_outlined, size: 18),
                  label: const Text(
                    'Desbloquear',
                    style: TextStyle(fontSize: 15),
                  ),
                  style: TextButton.styleFrom(foregroundColor: azul),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
