import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../apis/noticias_api.dart';
import '../modelos/noticia.dart';

class TelaNoticias extends StatefulWidget {
  const TelaNoticias({super.key, this.token, this.ativa = false});

  final String? token;
  final bool ativa;

  @override
  State<TelaNoticias> createState() => _TelaNoticiasState();
}

class _TelaNoticiasState extends State<TelaNoticias> {
  static const String _chaveOcultarAviso =
      'cybersafe.noticias.aviso.moderacao.ocultar';
  static const Color fundo = Color(0xFF0C0D14);
  static const Color cartao = Color(0xFF1B2230);
  static const Color campo = Color(0xFF252F40);
  static const Color azul = Color(0xFF0878FF);
  static const Color textoSecundario = Color(0xFFAEB7C6);

  late final NoticiasApi api;
  final TextEditingController campoBusca = TextEditingController();
  final TextEditingController campoBuscaSugestoes = TextEditingController();
  List<Noticia> noticias = [];
  List<Noticia> minhasSugestoes = [];
  bool carregando = true;
  int abaAtual = 0;
  String? erro;

  @override
  void initState() {
    super.initState();
    api = NoticiasApi(token: widget.token);
    carregarNoticias();
  }

  @override
  void didUpdateWidget(covariant TelaNoticias oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.ativa && widget.ativa) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _exibirAvisoSeNecessario();
      });
    }
  }

  @override
  void dispose() {
    campoBusca.dispose();
    campoBuscaSugestoes.dispose();
    super.dispose();
  }

  Future<void> carregarNoticias({String? busca}) async {
    setState(() {
      carregando = true;
      erro = null;
    });
    try {
      final resultado = await api.listar(busca: busca ?? campoBusca.text);
      List<Noticia> sugestoes = [];
      try {
        sugestoes = await api.listarMinhas();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        noticias = resultado;
        minhasSugestoes = sugestoes;
        carregando = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        carregando = false;
        erro = 'Não foi possível carregar as notícias.';
      });
      debugPrint('Erro ao carregar notícias: $exception');
    }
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
                'Conteúdo analisado antes da publicação',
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
                    'As sugestões passam por moderação antes de serem '
                    'disponibilizadas à comunidade.',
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

  Future<void> _enviarSugestao() async {
    final enviado = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: cartao,
      isScrollControlled: true,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: azul),
      ),
      builder: (_) => _FormularioNoticia(api: api),
    );
    if (enviado == true && mounted) {
      await carregarNoticias();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sugestão enviada para análise.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
    }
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
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notícias',
              style: TextStyle(
                color: Colors.white,
                fontSize: 29,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'INTELIGÊNCIA COLETIVA',
              style: TextStyle(
                color: azul,
                fontSize: 16,
                letterSpacing: 1.2,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: DefaultTabController(
        length: 2,
        child: RefreshIndicator(
          onRefresh: carregarNoticias,
          color: azul,
          backgroundColor: cartao,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            children: [
              const SizedBox(height: 18),
              TabBar(
                onTap: (indice) => setState(() => abaAtual = indice),
                indicatorColor: azul,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: textoSecundario,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: const TextStyle(fontSize: 13),
                tabs: const [
                  Tab(text: 'PUBLICADAS'),
                  Tab(text: 'MINHAS SUGESTÕES'),
                ],
              ),
              const SizedBox(height: 20),
              if (abaAtual == 0) _abaPublicadas() else _secaoMinhasSugestoes(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _abaPublicadas() {
    return Column(
      children: [
        TextField(
          controller: campoBusca,
          onSubmitted: (_) => carregarNoticias(),
          style: const TextStyle(color: Colors.white, fontSize: 17),
          decoration: InputDecoration(
            hintText: 'Pesquisar notícias publicadas...',
            hintStyle: const TextStyle(color: textoSecundario, fontSize: 17),
            prefixIcon: const Icon(Icons.search, color: textoSecundario),
            suffixIcon: IconButton(
              onPressed: carregarNoticias,
              icon: const Icon(Icons.arrow_forward, color: azul),
            ),
            filled: true,
            fillColor: campo,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'PUBLICADAS PELA CYBERSAFE',
              style: TextStyle(
                color: textoSecundario,
                fontSize: 13,
                letterSpacing: 0.8,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${noticias.length} notícia${noticias.length == 1 ? '' : 's'}',
              style: const TextStyle(color: textoSecundario, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _conteudo(),
      ],
    );
  }

  Widget _secaoMinhasSugestoes() {
    final termo = campoBuscaSugestoes.text.trim().toLowerCase();
    final sugestoesFiltradas = minhasSugestoes.where((noticia) {
      if (termo.isEmpty) return true;

      return noticia.titulo.toLowerCase().contains(termo) ||
          noticia.resumo.toLowerCase().contains(termo);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 48,
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _enviarSugestao,
            icon: const Icon(Icons.add, size: 20),
            label: const Text(
              'Enviar notícia',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: azul,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: campoBuscaSugestoes,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 17),
          decoration: InputDecoration(
            hintText: 'Pesquisar minhas sugestões...',
            hintStyle: const TextStyle(color: textoSecundario, fontSize: 16),
            prefixIcon: const Icon(Icons.search, color: textoSecundario),
            suffixIcon: campoBuscaSugestoes.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      campoBuscaSugestoes.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close, color: textoSecundario),
                  ),
            filled: true,
            fillColor: campo,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'MINHAS SUGESTÕES',
          style: TextStyle(
            color: textoSecundario,
            fontSize: 13,
            letterSpacing: 0.8,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        if (minhasSugestoes.isEmpty)
          const Text(
            'Você ainda não enviou nenhuma sugestão.',
            style: TextStyle(color: textoSecundario, fontSize: 14),
          )
        else if (sugestoesFiltradas.isEmpty)
          const Text(
            'Nenhuma sugestão encontrada.',
            style: TextStyle(color: textoSecundario, fontSize: 14),
          )
        else
          ...sugestoesFiltradas.map(_cartaoMinhaSugestao),
      ],
    );
  }

  Widget _cartaoMinhaSugestao(Noticia noticia) {
    final rejeitada = noticia.status == 'rejeitada';
    final publicada = noticia.status == 'publicada';
    final cor = publicada
        ? const Color(0xFF4CD964)
        : rejeitada
        ? Colors.redAccent
        : const Color(0xFFFFB000);
    final status = publicada
        ? 'PUBLICADA'
        : rejeitada
        ? 'REJEITADA'
        : 'AGUARDANDO ANÁLISE';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cartao,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: cor.withValues(alpha: .45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  noticia.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                status,
                style: TextStyle(
                  color: cor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (rejeitada && noticia.justificativa != null) ...[
            const SizedBox(height: 8),
            Text(
              'Motivo: ${noticia.justificativa}',
              style: const TextStyle(
                color: textoSecundario,
                fontSize: 16,
                height: 1.35,
              ),
            ),
          ],
        ],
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
            onPressed: carregarNoticias,
            child: const Text(
              'Tentar novamente',
              style: TextStyle(fontSize: 15),
            ),
          ),
        ],
      );
    }
    if (noticias.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text(
            'Nenhuma notícia publicada encontrada.',
            style: TextStyle(color: textoSecundario, fontSize: 14),
          ),
        ),
      );
    }
    return Column(
      children: noticias
          .map(
            (noticia) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: CartaoNoticia(noticia: noticia),
            ),
          )
          .toList(),
    );
  }
}

class _FormularioNoticia extends StatefulWidget {
  const _FormularioNoticia({required this.api});
  final NoticiasApi api;

  @override
  State<_FormularioNoticia> createState() => _FormularioNoticiaState();
}

class _FormularioNoticiaState extends State<_FormularioNoticia> {
  final titulo = TextEditingController();
  final resumo = TextEditingController();
  final fonte = TextEditingController();
  final autor = TextEditingController();
  bool anonima = false;
  bool enviando = false;
  String? erro;

  @override
  void dispose() {
    titulo.dispose();
    resumo.dispose();
    fonte.dispose();
    autor.dispose();
    super.dispose();
  }

  Future<void> enviar() async {
    if (titulo.text.trim().isEmpty ||
        resumo.text.trim().isEmpty ||
        fonte.text.trim().isEmpty) {
      setState(() => erro = 'Preencha o título, o resumo e o link da fonte.');
      return;
    }
    if (!RegExp(r'^https?://').hasMatch(fonte.text.trim())) {
      setState(
        () => erro = 'O link da fonte deve começar com http:// ou https://.',
      );
      return;
    }
    setState(() {
      enviando = true;
      erro = null;
    });
    try {
      await widget.api.sugerir(
        titulo: titulo.text.trim(),
        resumo: resumo.text.trim(),
        fonteUrl: fonte.text.trim(),
        anonima: anonima,
        autorNome: autor.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        enviando = false;
        erro = exception.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        18,
        22,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sugerir uma notícia',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Inclua a fonte original para facilitar a análise.',
              style: TextStyle(
                color: _TelaNoticiasState.textoSecundario,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            _campo('TÍTULO', titulo, 'Resuma a notícia em uma frase'),
            const SizedBox(height: 14),
            _campo(
              'RESUMO',
              resumo,
              'Explique o que aconteceu e por que é relevante',
              maxLines: 5,
              maxLength: 600,
            ),
            const SizedBox(height: 14),
            _campo(
              'LINK DA FONTE',
              fonte,
              'https://site-da-noticia.com',
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 14),
            _campo('NOME (opcional)', autor, 'Seu nome'),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: anonima,
              onChanged: (valor) => setState(() => anonima = valor),
              title: const Text(
                'Publicar de forma anônima',
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
              subtitle: const Text(
                'Seu nome não será exibido se a notícia for aprovada.',
                style: TextStyle(
                  color: _TelaNoticiasState.textoSecundario,
                  fontSize: 13,
                ),
              ),
              activeThumbColor: Colors.white,
              activeTrackColor: _TelaNoticiasState.azul,
            ),
            if (erro != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  erro!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 14),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: enviando ? null : enviar,
                icon: enviando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined, size: 18),
                label: Text(
                  enviando ? 'Enviando...' : 'Enviar para aprovação',
                  style: const TextStyle(fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _TelaNoticiasState.azul,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campo(
    String rotulo,
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: const TextStyle(
            color: _TelaNoticiasState.textoSecundario,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF8D98A9), fontSize: 15),
            filled: true,
            fillColor: _TelaNoticiasState.campo,
            counterText: maxLength == null ? null : '',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _TelaNoticiasState.azul),
            ),
          ),
        ),
      ],
    );
  }
}

class CartaoNoticia extends StatelessWidget {
  const CartaoNoticia({super.key, required this.noticia});
  final Noticia noticia;

  Future<void> _abrirFonte(BuildContext context) async {
    final valor = noticia.fonteUrl.trim();
    final url = Uri.tryParse(valor);

    if (url == null || (url.scheme != 'http' && url.scheme != 'https')) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O link desta notícia é inválido.')),
      );
      return;
    }

    final abriu = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!abriu && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF1B2230),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF2B3445)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 4, color: const Color(0xFF0878FF)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16452F),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Text(
                        'PUBLICADA',
                        style: TextStyle(
                          color: Color(0xFF4CD964),
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      _formatarData(noticia.publicadaEm ?? noticia.criadoEm),
                      style: const TextStyle(
                        color: Color(0xFFAEB7C6),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  noticia.titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  noticia.resumo,
                  style: const TextStyle(
                    color: Color(0xFFAEB7C6),
                    fontSize: 16,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () => _abrirFonte(context),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.open_in_new,
                          size: 17,
                          color: Color(0xFF6EA8FF),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Fonte: ${noticia.fonteUrl}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF6EA8FF),
                              fontSize: 14,
                              decoration: TextDecoration.underline,
                              decorationColor: Color(0xFF6EA8FF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Por ${noticia.autor}',
                  style: const TextStyle(
                    color: Color(0xFFAEB7C6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatarData(String valor) {
    final data = DateTime.tryParse(valor)?.toLocal();
    if (data == null) return valor;
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }
}
