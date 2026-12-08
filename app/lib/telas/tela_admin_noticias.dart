import 'package:flutter/material.dart';

import '../controladores/controlador_admin.dart';
import '../modelos/noticia.dart';

class TelaAdminNoticias extends StatefulWidget {
  const TelaAdminNoticias({super.key, required this.controlador});

  final ControladorAdmin controlador;

  @override
  State<TelaAdminNoticias> createState() => _TelaAdminNoticiasState();
}

class _TelaAdminNoticiasState extends State<TelaAdminNoticias> {
  final _campoBusca = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controlador.addListener(_atualizarTela);
    widget.controlador.carregarNoticias();
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_atualizarTela);
    _campoBusca.dispose();
    super.dispose();
  }

  void _atualizarTela() {
    if (mounted) setState(() {});
  }

  List<Noticia> get _noticiasFiltradas {
    final busca = _campoBusca.text.trim().toLowerCase();
    final status = widget.controlador.filtroNoticias;

    return widget.controlador.noticias.where((noticia) {
      final correspondeAoStatus = noticia.status == status;
      final correspondeABusca =
          busca.isEmpty ||
          noticia.titulo.toLowerCase().contains(busca) ||
          noticia.resumo.toLowerCase().contains(busca);

      return correspondeAoStatus && correspondeABusca;
    }).toList();
  }

  Future<void> _aprovar(Noticia noticia) async {
    final sucesso = await widget.controlador.aprovar(noticia);
    if (!mounted || sucesso) return;
    _mostrarErro();
  }

  Future<void> _rejeitar(Noticia noticia) async {
    final justificativa = await _pedirJustificativa();
    if (justificativa == null || justificativa.trim().isEmpty) return;

    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    final sucesso = await widget.controlador.rejeitar(
      noticia,
      justificativa: justificativa.trim(),
    );
    if (!mounted || sucesso) return;
    _mostrarErro();
  }

  Future<void> _excluir(Noticia noticia) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Excluir notícia?', style: TextStyle(fontSize: 20)),
        content: Text(
          'A notícia “${noticia.titulo}” será removida permanentemente.',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _Cores.vermelho),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );

    if (confirmou != true || !mounted) return;

    final sucesso = await widget.controlador.removerNoticia(noticia);
    if (!mounted) return;

    if (sucesso) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notícia excluída com sucesso.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
    } else {
      _mostrarErro();
    }
  }

  Future<String?> _pedirJustificativa() async {
    final campo = TextEditingController();

    final resultado = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Rejeitar notícia', style: TextStyle(fontSize: 20)),
        content: TextField(
          controller: campo,
          maxLines: 3,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: const InputDecoration(
            hintText: 'Informe o motivo da rejeição',
            hintStyle: TextStyle(fontSize: 15),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _Cores.vermelho),
            onPressed: () => Navigator.of(dialogContext).pop(campo.text),
            child: const Text('Rejeitar', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      campo.dispose();
    });
    return resultado;
  }

  void _mostrarErro() {
    final mensagem = widget.controlador.erro;
    if (mensagem == null || mensagem.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem, style: const TextStyle(fontSize: 15))),
    );
    widget.controlador.limparErro();
  }

  @override
  Widget build(BuildContext context) {
    final controlador = widget.controlador;
    final noticias = _noticiasFiltradas;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      children: [
        const Text(
          'Notícias',
          style: TextStyle(
            color: Colors.white,
            fontSize: 29,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'PAINEL DO ADMINISTRADOR',
          style: TextStyle(
            color: _Cores.azul,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: .8,
          ),
        ),
        const SizedBox(height: 20),
        _filtros(controlador),
        const SizedBox(height: 18),
        TextField(
          controller: _campoBusca,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 17),
          decoration: InputDecoration(
            hintText: 'Pesquisar notícias...',
            hintStyle: const TextStyle(
              color: _Cores.textoSecundario,
              fontSize: 17,
            ),
            prefixIcon: const Icon(Icons.search, color: _Cores.textoSecundario),
            filled: true,
            fillColor: _Cores.cartao,
            border: _borda(),
            enabledBorder: _borda(),
            focusedBorder: _borda(cor: _Cores.azul),
          ),
        ),
        const SizedBox(height: 22),
        if (controlador.carregando && noticias.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator(color: _Cores.azul)),
          )
        else if (noticias.isEmpty)
          _estadoVazio()
        else
          ...noticias.map(_cartaoNoticia),
      ],
    );
  }

  Widget _filtros(ControladorAdmin controlador) {
    return Row(
      children: [
        Expanded(
          child: _Filtro(
            valor: '${controlador.quantidadeNoticias('pendente')}',
            titulo: 'Pendentes',
            selecionado: controlador.filtroNoticias == 'pendente',
            cor: _Cores.textoSecundario,
            onTap: () => controlador.carregarNoticias(status: 'pendente'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Filtro(
            valor: '${controlador.quantidadeNoticias('publicada')}',
            titulo: 'Publicadas',
            selecionado: controlador.filtroNoticias == 'publicada',
            cor: _Cores.textoSecundario,
            onTap: () => controlador.carregarNoticias(status: 'publicada'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Filtro(
            valor: '${controlador.quantidadeNoticias('rejeitada')}',
            titulo: 'Rejeitadas',
            selecionado: controlador.filtroNoticias == 'rejeitada',
            cor: _Cores.textoSecundario,
            onTap: () => controlador.carregarNoticias(status: 'rejeitada'),
          ),
        ),
      ],
    );
  }

  Widget _cartaoNoticia(Noticia noticia) {
    final pendente = noticia.status == 'pendente';
    final rejeitada = noticia.status == 'rejeitada';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: pendente
              ? _Cores.amarelo.withValues(alpha: .45)
              : _Cores.borda,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _EtiquetaStatus(status: noticia.status),
              const Spacer(),
              Text(
                _formatarDataHora(noticia.criadoEm),
                style: const TextStyle(
                  color: _Cores.textoSecundario,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            noticia.titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            noticia.resumo,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _Cores.textoSecundario,
              fontSize: 16,
              height: 1.45,
            ),
          ),
          if (rejeitada &&
              noticia.justificativa != null &&
              noticia.justificativa!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _Cores.vermelho.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _Cores.vermelho.withValues(alpha: .30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Motivo da rejeição',
                    style: TextStyle(
                      color: _Cores.vermelho,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    noticia.justificativa!.trim(),
                    style: const TextStyle(
                      color: _Cores.textoSecundario,
                      fontSize: 16,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Exibição pública: ${noticia.autor}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _Cores.textoSecundario,
                    fontSize: 14,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.open_in_new, size: 13),
                label: const Text('Ver fonte', style: TextStyle(fontSize: 16)),
                style: TextButton.styleFrom(
                  foregroundColor: _Cores.azul,
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(fontSize: 12),
                ),
              ),
              IconButton(
                onPressed: () => _excluir(noticia),
                icon: const Icon(Icons.delete_outline),
                color: _Cores.vermelho,
                tooltip: 'Excluir notícia',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (pendente) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejeitar(noticia),
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    label: const Text('REJEITAR'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _Cores.vermelho,
                      side: BorderSide(
                        color: _Cores.vermelho.withValues(alpha: .45),
                      ),
                      minimumSize: const Size.fromHeight(36),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _aprovar(noticia),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('APROVAR'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _Cores.verde,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(36),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatarDataHora(String valor) {
    final data = DateTime.tryParse(valor)?.toLocal();
    if (data == null) return valor;

    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');

    return '$dia/$mes/${data.year} $hora:$minuto';
  }

  Widget _estadoVazio() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.newspaper_outlined, color: _Cores.textoSecundario),
          const SizedBox(height: 8),
          const Text(
            'Nenhuma notícia encontrada.',
            style: TextStyle(color: _Cores.textoSecundario, fontSize: 16),
          ),
          if (widget.controlador.erro != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _mostrarErro,
              child: const Text('Ver erro', style: TextStyle(fontSize: 15)),
            ),
          ],
        ],
      ),
    );
  }

  OutlineInputBorder _borda({Color cor = _Cores.borda}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: cor),
    );
  }
}

class _Filtro extends StatelessWidget {
  const _Filtro({
    required this.valor,
    required this.titulo,
    required this.selecionado,
    required this.cor,
    required this.onTap,
  });

  final String valor;
  final String titulo;
  final bool selecionado;
  final Color cor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 82,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selecionado
              ? _Cores.azul.withValues(alpha: .18)
              : _Cores.cartao,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selecionado ? _Cores.azul : _Cores.borda,
            width: selecionado ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              valor,
              style: TextStyle(
                color: selecionado ? Colors.white : _Cores.textoSecundario,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              titulo,
              style: TextStyle(
                color: selecionado ? Colors.white : _Cores.textoSecundario,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EtiquetaStatus extends StatelessWidget {
  const _EtiquetaStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final pendente = status == 'pendente';
    final cor = pendente ? _Cores.amarelo : _Cores.textoSecundario;
    final texto = pendente ? 'AGUARDANDO ANÁLISE' : status.toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(color: cor, fontSize: 13, fontWeight: FontWeight.bold),
      ),
    );
  }
}

abstract final class _Cores {
  static const cartao = Color(0xFF1E2430);
  static const borda = Color(0xFF2B3445);
  static const azul = Color(0xFF0066FF);
  static const amarelo = Color(0xFFFFB000);
  static const verde = Color(0xFF48DC67);
  static const vermelho = Color(0xFFFF5C70);
  static const textoSecundario = Color(0xFFAEB7C6);
}
