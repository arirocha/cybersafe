import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../apis/forum_api.dart';
import '../modelos/forum.dart';

class TelaForum extends StatefulWidget {
  const TelaForum({super.key, this.ativa = false, this.token, this.usuarioId});

  final bool ativa;
  final String? token;
  final int? usuarioId;

  @override
  State<TelaForum> createState() => _TelaForumState();
}

class _TelaForumState extends State<TelaForum> {
  static const String _chaveOcultarAviso =
      'cybersafe.forum.aviso.seguranca.ocultar';
  static const fundo = Color(0xFF0C0D14);
  static const cartao = Color(0xFF1B2230);
  static const campo = Color(0xFF252F40);
  static const azul = Color(0xFF0878FF);
  static const textoSecundario = Color(0xFFAEB7C6);

  late final ForumApi api = ForumApi(token: widget.token);
  final busca = TextEditingController();
  List<ForumPublicacao> publicacoes = [];
  Map<int, List<ForumResposta>> respostasPorPublicacao = {};
  bool carregando = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    carregarPublicacoes();
  }

  @override
  void didUpdateWidget(covariant TelaForum oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.ativa && widget.ativa) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _exibirAvisoSeNecessario();
      });
    }
  }

  @override
  void dispose() {
    busca.dispose();
    super.dispose();
  }

  Future<void> carregarPublicacoes() async {
    setState(() {
      carregando = true;
      erro = null;
    });
    try {
      final resultado = await api.listar(busca: busca.text);
      final respostas = <int, List<ForumResposta>>{};
      for (final publicacao in resultado) {
        respostas[publicacao.id] = await api.listarRespostas(publicacao.id);
      }
      if (!mounted) return;
      setState(() {
        publicacoes = resultado;
        respostasPorPublicacao = respostas;
        carregando = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        carregando = false;
        erro = 'Não foi possível carregar o fórum.';
      });
      debugPrint('Erro ao carregar fórum: $exception');
    }
  }

  Future<void> _alternarCurtida(ForumPublicacao publicacao) async {
    try {
      final resultado = await api.alternarCurtida(publicacao.id);
      if (!mounted) return;
      setState(() {
        publicacoes = publicacoes.map((item) {
          if (item.id != publicacao.id) return item;
          return ForumPublicacao(
            id: item.id,
            titulo: item.titulo,
            texto: item.texto,
            autorNome: item.autorNome,
            criadoEm: item.criadoEm,
            curtidas: resultado.curtidas,
            respostas: item.respostas,
            respostaPreview: item.respostaPreview,
            usuarioId: item.usuarioId,
            curtidaPeloUsuario: resultado.curtidaPeloUsuario,
            autorBloqueado: item.autorBloqueado,
          );
        }).toList();
      });
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exception.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _excluirPublicacao(ForumPublicacao publicacao) async {
    final confirmar = await _confirmarExclusao('Apagar esta dúvida?');
    if (confirmar != true) return;
    try {
      await api.excluirPublicacao(publicacao.id);
      if (!mounted) return;
      await carregarPublicacoes();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exception.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _excluirResposta(ForumResposta resposta) async {
    final confirmar = await _confirmarExclusao('Apagar esta resposta?');
    if (confirmar != true) return;
    try {
      await api.excluirResposta(resposta.id);
      if (!mounted) return;
      await carregarPublicacoes();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exception.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<bool?> _confirmarExclusao(String titulo) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cartao,
        title: Text(titulo, style: const TextStyle(fontSize: 20)),
        content: const Text(
          'Esse conteúdo será removido do fórum.',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
  }

  Future<void> _exibirAvisoSeNecessario() async {
    final preferencias = await SharedPreferences.getInstance();
    final ocultar = preferencias.getBool(_chaveOcultarAviso) ?? false;
    if (ocultar || !mounted) return;

    var naoExibirNovamente = false;
    final resultado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, atualizarDialogo) {
            return AlertDialog(
              backgroundColor: cartao,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFF183A6D)),
              ),
              titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
              contentPadding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              title: const Text(
                'Proteja seus dados pessoais',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  height: 1.2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Não publique senhas, documentos, códigos de verificação '
                    'ou outros dados pessoais.',
                    style: TextStyle(
                      color: textoSecundario,
                      fontSize: 16,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Checkbox(
                        value: naoExibirNovamente,
                        onChanged: (valor) {
                          atualizarDialogo(
                            () => naoExibirNovamente = valor ?? false,
                          );
                        },
                        activeColor: azul,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Não exibir essa mensagem novamente',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: textoSecundario,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: azul,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(58, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  child: const Text(
                    'OK',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (resultado == true && naoExibirNovamente) {
      await preferencias.setBool(_chaveOcultarAviso, true);
    }
  }

  Future<void> novaPergunta() async {
    final criada = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: cartao,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FormularioForum(api: api),
    );
    if (criada != true) return;

    await carregarPublicacoes();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Dúvida publicada com sucesso.',
          style: TextStyle(fontSize: 15),
        ),
      ),
    );
  }

  Future<void> responder(ForumPublicacao publicacao) async {
    final respondeu = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: cartao,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FormularioResposta(api: api, publicacao: publicacao),
    );
    if (respondeu == true && mounted) await carregarPublicacoes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundo,
      appBar: AppBar(
        backgroundColor: fundo,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 24,
        toolbarHeight: 92,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Fórum',
              style: TextStyle(
                color: Colors.white,
                fontSize: 31,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'COMUNIDADE CYBERSAFE',
              style: TextStyle(
                color: azul,
                fontSize: 13,
                letterSpacing: 1.1,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: carregarPublicacoes,
        color: azul,
        backgroundColor: cartao,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          children: [
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: novaPergunta,
                icon: const Icon(Icons.add_box_outlined, size: 19),
                label: const Text(
                  'Nova dúvida',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: azul,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: busca,
              onSubmitted: (_) => carregarPublicacoes(),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Pesquisar dúvidas...',
                hintStyle: const TextStyle(
                  color: textoSecundario,
                  fontSize: 16,
                ),
                prefixIcon: const Icon(Icons.search, color: textoSecundario),
                suffixIcon: IconButton(
                  onPressed: carregarPublicacoes,
                  icon: const Icon(Icons.arrow_forward, color: azul),
                ),
                filled: true,
                fillColor: campo,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 21),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'DÚVIDAS RECENTES',
                  style: TextStyle(
                    color: textoSecundario,
                    fontSize: 13,
                    letterSpacing: .8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${publicacoes.length} publicação${publicacoes.length == 1 ? '' : 'ões'}',
                  style: const TextStyle(color: textoSecundario, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _conteudo(),
          ],
        ),
      ),
    );
  }

  Widget _conteudo() {
    if (carregando) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: azul)),
      );
    }

    if (erro != null) {
      return Column(
        children: [
          Text(
            erro!,
            style: const TextStyle(color: textoSecundario, fontSize: 14),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: carregarPublicacoes,
            child: const Text(
              'Tentar novamente',
              style: TextStyle(fontSize: 15),
            ),
          ),
        ],
      );
    }

    if (publicacoes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text(
            'Nenhuma dúvida encontrada.',
            style: TextStyle(color: textoSecundario, fontSize: 14),
          ),
        ),
      );
    }

    return Column(
      children: publicacoes.map((publicacao) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _CartaoDiscussao(
            publicacao: publicacao,
            respostas: respostasPorPublicacao[publicacao.id] ?? const [],
            usuarioId: widget.usuarioId,
            aoResponder: () => responder(publicacao),
            aoCurtir: () => _alternarCurtida(publicacao),
            aoExcluirPublicacao: () => _excluirPublicacao(publicacao),
            aoExcluirResposta: _excluirResposta,
          ),
        );
      }).toList(),
    );
  }
}

class _CartaoDiscussao extends StatelessWidget {
  const _CartaoDiscussao({
    required this.publicacao,
    required this.respostas,
    required this.usuarioId,
    required this.aoResponder,
    required this.aoCurtir,
    required this.aoExcluirPublicacao,
    required this.aoExcluirResposta,
  });
  final ForumPublicacao publicacao;
  final List<ForumResposta> respostas;
  final int? usuarioId;
  final VoidCallback aoResponder;
  final VoidCallback aoCurtir;
  final VoidCallback aoExcluirPublicacao;
  final ValueChanged<ForumResposta> aoExcluirResposta;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
      decoration: BoxDecoration(
        color: _TelaForumState.cartao,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF2B3445)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: const Color(0xFF102C56),
                child: Text(
                  _iniciais(publicacao.autorNome),
                  style: const TextStyle(
                    color: _TelaForumState.azul,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  publicacao.autorNome,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                _data(publicacao.criadoEm),
                style: const TextStyle(
                  color: _TelaForumState.textoSecundario,
                  fontSize: 13,
                ),
              ),
              if (publicacao.usuarioId != null &&
                  publicacao.usuarioId == usuarioId)
                IconButton(
                  onPressed: aoExcluirPublicacao,
                  icon: const Icon(Icons.delete_outline, size: 19),
                  color: Colors.redAccent,
                  tooltip: 'Apagar dúvida',
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            publicacao.titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              height: 1.25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            publicacao.texto,
            style: const TextStyle(
              color: _TelaForumState.textoSecundario,
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              IconButton(
                onPressed: aoCurtir,
                icon: Icon(
                  publicacao.curtidaPeloUsuario
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: publicacao.curtidaPeloUsuario
                      ? Colors.redAccent
                      : _TelaForumState.textoSecundario,
                  size: 18,
                ),
                tooltip: publicacao.curtidaPeloUsuario
                    ? 'Remover curtida'
                    : 'Curtir',
                visualDensity: VisualDensity.compact,
              ),
              Text(
                '${publicacao.curtidas}',
                style: const TextStyle(
                  color: _TelaForumState.textoSecundario,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 14),
              TextButton.icon(
                onPressed: aoResponder,
                icon: const Icon(Icons.chat_bubble_outline, size: 17),
                label: Text(
                  '${publicacao.respostas} resposta${publicacao.respostas == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
          if (respostas.isNotEmpty) ...[
            const SizedBox(height: 9),
            ...respostas.map(
              (resposta) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
                decoration: BoxDecoration(
                  color: _TelaForumState.cartao,
                  borderRadius: BorderRadius.circular(10),
                  border: const Border(
                    left: BorderSide(color: _TelaForumState.azul, width: 2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            resposta.autorNome,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            resposta.texto,
                            style: const TextStyle(
                              color: _TelaForumState.textoSecundario,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (resposta.usuarioId != null &&
                        resposta.usuarioId == usuarioId)
                      IconButton(
                        onPressed: () => aoExcluirResposta(resposta),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        color: Colors.redAccent,
                        tooltip: 'Apagar resposta',
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
            ),
          ] else if (publicacao.respostaPreview != null) ...[
            const SizedBox(height: 9),
            Text(
              'Resposta: ${publicacao.respostaPreview!.texto}',
              style: const TextStyle(
                color: _TelaForumState.textoSecundario,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _iniciais(String nome) {
    final partes = nome.trim().split(RegExp(r'\s+'));
    return partes
        .take(2)
        .map((parte) => parte.isEmpty ? '' : parte[0].toUpperCase())
        .join();
  }

  static String _data(String valor) {
    final data = DateTime.tryParse(valor)?.toLocal();
    return data == null
        ? valor
        : '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}';
  }
}

class _FormularioForum extends StatefulWidget {
  const _FormularioForum({required this.api});
  final ForumApi api;
  @override
  State<_FormularioForum> createState() => _FormularioForumState();
}

class _FormularioForumState extends State<_FormularioForum> {
  final titulo = TextEditingController();
  final texto = TextEditingController();
  bool enviando = false;
  String? erro;
  @override
  void dispose() {
    titulo.dispose();
    texto.dispose();
    super.dispose();
  }

  Future<void> enviar() async {
    if (titulo.text.trim().isEmpty || texto.text.trim().isEmpty) {
      setState(() => erro = 'Preencha o título e o texto da dúvida.');
      return;
    }
    setState(() {
      enviando = true;
      erro = null;
    });
    try {
      await widget.api.criarPublicacao(
        titulo: titulo.text.trim(),
        texto: texto.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) {
        setState(() {
          enviando = false;
          erro = exception.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _formulario(
    context,
    'Compartilhe sua dúvida',
    'Qual é a sua dúvida?',
    'Conte o que aconteceu e dê o contexto necessário...',
    titulo,
    texto,
    enviar,
    enviando,
    erro,
  );
}

class _FormularioResposta extends StatefulWidget {
  const _FormularioResposta({required this.api, required this.publicacao});
  final ForumApi api;
  final ForumPublicacao publicacao;
  @override
  State<_FormularioResposta> createState() => _FormularioRespostaState();
}

class _FormularioRespostaState extends State<_FormularioResposta> {
  final texto = TextEditingController();
  bool enviando = false;
  String? erro;
  @override
  void dispose() {
    texto.dispose();
    super.dispose();
  }

  Future<void> enviar() async {
    if (texto.text.trim().isEmpty) {
      setState(() => erro = 'Escreva uma resposta.');
      return;
    }
    setState(() {
      enviando = true;
      erro = null;
    });
    try {
      await widget.api.criarResposta(
        publicacaoId: widget.publicacao.id,
        texto: texto.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) {
        setState(() {
          enviando = false;
          erro = exception.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _formulario(
    context,
    'Responder à dúvida',
    'Sua resposta',
    'Compartilhe uma orientação útil...',
    null,
    texto,
    enviar,
    enviando,
    erro,
  );
}

Widget _formulario(
  BuildContext context,
  String titulo,
  String hintTitulo,
  String hintTexto,
  TextEditingController? controladorTitulo,
  TextEditingController controladorTexto,
  Future<void> Function() enviar,
  bool enviando,
  String? erro,
) {
  return Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      18,
      20,
      18 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 17),
          if (controladorTitulo != null)
            TextField(
              controller: controladorTitulo,
              decoration: _decoracaoForum(hintTitulo),
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          if (controladorTitulo != null) const SizedBox(height: 12),
          TextField(
            controller: controladorTexto,
            maxLines: 4,
            maxLength: 500,
            decoration: _decoracaoForum(hintTexto),
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          if (erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                erro,
                style: const TextStyle(color: Colors.redAccent, fontSize: 14),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: enviando ? null : enviar,
              icon: enviando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined, size: 17),
              label: Text(
                enviando ? 'Enviando...' : 'Publicar',
                style: const TextStyle(fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _TelaForumState.azul,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

InputDecoration _decoracaoForum(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: Color(0xFF8D98A9), fontSize: 15),
  filled: true,
  fillColor: _TelaForumState.campo,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: _TelaForumState.azul),
  ),
);
