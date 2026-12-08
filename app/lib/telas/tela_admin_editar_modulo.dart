import 'package:flutter/material.dart';

import '../controladores/controlador_admin.dart';

class TelaAdminEditarModulo extends StatefulWidget {
  const TelaAdminEditarModulo({
    super.key,
    required this.controlador,
    required this.modulo,
  });

  final ControladorAdmin controlador;
  final ModuloAdmin modulo;

  @override
  State<TelaAdminEditarModulo> createState() => _TelaAdminEditarModuloState();
}

class _TelaAdminEditarModuloState extends State<TelaAdminEditarModulo> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _descricao;
  late String _icone;
  late String _cor;
  int _aba = 0;
  bool _salvando = false;

  static const _icones = <String>[
    'lock-keyhole',
    'shield-check',
    'mail-warning',
    'wifi',
    'bug',
    'eye',
    'book',
    'globe',
    'puzzle',
    'warning',
    'key',
    'mail',
    'laptop',
    'fingerprint',
    'phone',
    'target',
  ];

  static const _cores = <String>[
    '#0066FF',
    '#7A3CFF',
    '#48DC67',
    '#FFB000',
    '#FF5C70',
    '#06B6D4',
  ];

  @override
  void initState() {
    super.initState();
    _titulo = TextEditingController(text: widget.modulo.titulo);
    _descricao = TextEditingController(text: widget.modulo.subtitulo);
    _icone = widget.modulo.icone;
    _cor = widget.modulo.corDestaque;
    widget.controlador.addListener(_atualizarTela);
  }

  void _atualizarTela() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_atualizarTela);
    _titulo.dispose();
    _descricao.dispose();
    super.dispose();
  }

  void _trocarAba(int indice) {
    setState(() => _aba = indice);
    if (indice == 1) {
      widget.controlador.carregarLicoes(widget.modulo.id);
    } else if (indice == 2) {
      widget.controlador.carregarQuestoes(widget.modulo.id);
    }
  }

  Future<void> _salvar() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formulario.currentState?.validate() ?? false)) return;

    setState(() => _salvando = true);
    final atualizado = ModuloAdmin(
      id: widget.modulo.id,
      titulo: _titulo.text.trim(),
      subtitulo: _descricao.text.trim(),
      questoes: widget.modulo.questoes,
      licoes: widget.modulo.licoes,
      icone: _icone,
      corDestaque: _cor,
      ativo: widget.modulo.ativo,
    );

    final sucesso = await widget.controlador.salvarEdicaoModulo(atualizado);
    if (!mounted) return;

    setState(() => _salvando = false);
    if (sucesso) {
      Navigator.of(context).pop(true);
    } else {
      final mensagem = widget.controlador.erro ?? 'Não foi possível salvar.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensagem, style: const TextStyle(fontSize: 15))),
      );
      widget.controlador.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Cores.fundo,
      appBar: AppBar(
        backgroundColor: _Cores.fundo,
        elevation: 0,
        leading: IconButton(
          onPressed: _salvando ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.chevron_left),
        ),
        title: const Text(
          'GERENCIAR MÓDULO',
          style: TextStyle(
            color: _Cores.azul,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: .8,
          ),
        ),
      ),
      body: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          children: [
            _abas(),
            const SizedBox(height: 18),
            // Chave por aba: evita reaproveitar botões entre as abas, o que
            // animava TextStyles com valores de `inherit` diferentes.
            KeyedSubtree(
              key: ValueKey('aba-$_aba'),
              child: _aba == 0
                  ? _geral()
                  : _aba == 1
                  ? _licoes()
                  : _quiz(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _abas() {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          _abaBotao('GERAL', 0),
          _abaBotao('LIÇÃO', 1),
          _abaBotao('QUIZ', 2),
        ],
      ),
    );
  }

  Widget _abaBotao(String texto, int indice) {
    final selecionada = _aba == indice;
    return Expanded(
      child: GestureDetector(
        onTap: _salvando ? null : () => _trocarAba(indice),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selecionada ? _Cores.azul : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            texto,
            style: TextStyle(
              color: selecionada ? Colors.white : _Cores.textoSecundario,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _geral() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _rotulo('ÍCONE'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _icones.map(_botaoIcone).toList(),
        ),
        const SizedBox(height: 20),
        _rotulo('COR'),
        const SizedBox(height: 8),
        Wrap(spacing: 9, children: _cores.map(_botaoCor).toList()),
        const SizedBox(height: 20),
        _rotulo('TÍTULO'),
        const SizedBox(height: 7),
        TextFormField(
          controller: _titulo,
          enabled: !_salvando,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: _decoracao('Título do módulo'),
          validator: (valor) {
            if ((valor?.trim() ?? '').isEmpty) return 'Informe o título.';
            return null;
          },
        ),
        const SizedBox(height: 14),
        _rotulo('DESCRIÇÃO'),
        const SizedBox(height: 7),
        TextFormField(
          controller: _descricao,
          enabled: !_salvando,
          maxLines: 4,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: _decoracao('Descrição do módulo'),
          validator: (valor) {
            if ((valor?.trim() ?? '').isEmpty) return 'Informe a descrição.';
            return null;
          },
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton(
            onPressed: _salvando ? null : _salvar,
            style: FilledButton.styleFrom(
              backgroundColor: _Cores.azul,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: _salvando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'SALVAR ALTERAÇÕES',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: .5,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _quiz() {
    final questoes = widget.controlador.questoes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Questões do módulo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _salvando ? null : () => _abrirDialogoQuestao(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'Nova questão',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              style: TextButton.styleFrom(foregroundColor: _Cores.azul),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.controlador.carregando && questoes.isEmpty)
          const Padding(
            padding: EdgeInsets.all(36),
            child: Center(child: CircularProgressIndicator(color: _Cores.azul)),
          )
        else if (questoes.isEmpty)
          _estadoQuizVazio()
        else
          ...questoes.asMap().entries.map(
            (entrada) => _cartaoQuestao(entrada.key + 1, entrada.value),
          ),
      ],
    );
  }

  Widget _estadoQuizVazio() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Cores.borda),
      ),
      child: const Column(
        children: [
          Icon(Icons.quiz_outlined, color: _Cores.azul, size: 34),
          SizedBox(height: 10),
          Text(
            'Este módulo ainda não possui questões.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _Cores.textoSecundario, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _cartaoQuestao(int numero, QuestaoAdmin questao) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _Cores.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'QUESTÃO $numero',
                  style: const TextStyle(
                    color: _Cores.textoSecundario,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: .8,
                  ),
                ),
              ),
              IconButton(
                onPressed: _salvando
                    ? null
                    : () => _abrirDialogoQuestao(questao),
                icon: const Icon(Icons.edit_outlined, size: 19),
                color: _Cores.azul,
              ),
              IconButton(
                onPressed: _salvando ? null : () => _excluirQuestao(questao),
                icon: const Icon(Icons.delete_outline, size: 19),
                color: _Cores.vermelho,
              ),
            ],
          ),
          Text(
            questao.pergunta,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          ...questao.alternativas.map(
            (alternativa) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Icon(
                    alternativa.correta
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: alternativa.correta
                        ? const Color(0xFF48DC67)
                        : _Cores.textoSecundario,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      alternativa.texto,
                      style: const TextStyle(
                        color: _Cores.textoSecundario,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (questao.explicacao.trim().isNotEmpty) ...[
            const Divider(color: _Cores.borda, height: 20),
            Text(
              'Explicação: ${questao.explicacao}',
              style: const TextStyle(
                color: _Cores.textoSecundario,
                fontSize: 14,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _abrirDialogoQuestao([QuestaoAdmin? questao]) async {
    final pergunta = TextEditingController(text: questao?.pergunta ?? '');
    final explicacao = TextEditingController(text: questao?.explicacao ?? '');
    final alternativas = List.generate(4, (indice) {
      final existentes = questao?.alternativas ?? const <AlternativaAdmin>[];
      return TextEditingController(
        text: indice < existentes.length ? existentes[indice].texto : '',
      );
    });
    var correta = questao == null
        ? 0
        : questao.alternativas.indexWhere((alternativa) => alternativa.correta);
    if (correta < 0 || correta >= alternativas.length) correta = 0;

    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        var salvando = false;
        String? erro;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: _Cores.cartao,
            title: Text(
              questao == null ? 'Nova questão' : 'Editar questão',
              style: const TextStyle(fontSize: 20),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: pergunta,
                    enabled: !salvando,
                    maxLines: 3,
                    maxLength: 500,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: _decoracao('Pergunta'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: explicacao,
                    enabled: !salvando,
                    maxLines: 3,
                    maxLength: 500,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: _decoracao('Explicação da resposta (opcional)'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ALTERNATIVAS — selecione a correta',
                    style: TextStyle(
                      color: _Cores.textoSecundario,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<int>(
                    groupValue: correta,
                    onChanged: (valor) {
                      if (salvando || valor == null) return;
                      setDialogState(() => correta = valor);
                    },
                    child: Column(
                      children: alternativas
                          .asMap()
                          .entries
                          .map(
                            (entrada) => Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Radio<int>(
                                  value: entrada.key,
                                  activeColor: _Cores.azul,
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: TextField(
                                      controller: entrada.value,
                                      enabled: !salvando,
                                      maxLength: 250,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                      ),
                                      decoration: _decoracao(
                                        'Alternativa ${String.fromCharCode(65 + entrada.key)}',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  if (erro != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      erro!,
                      style: const TextStyle(
                        color: _Cores.vermelho,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: salvando
                    ? null
                    : () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
              ),
              FilledButton(
                onPressed: salvando
                    ? null
                    : () async {
                        final preenchidas = alternativas
                            .map((item) => item.text.trim())
                            .where((item) => item.isNotEmpty)
                            .toList();
                        if (pergunta.text.trim().isEmpty) {
                          setDialogState(() => erro = 'Informe a pergunta.');
                          return;
                        }
                        if (preenchidas.length < 2 ||
                            alternativas.any(
                              (item) => item.text.trim().isEmpty,
                            )) {
                          setDialogState(
                            () => erro = 'Preencha as quatro alternativas.',
                          );
                          return;
                        }

                        setDialogState(() {
                          salvando = true;
                          erro = null;
                        });

                        final dados = alternativas
                            .asMap()
                            .entries
                            .map(
                              (entrada) => AlternativaAdmin(
                                id: questao?.alternativas.length ?? 0,
                                questaoId: questao?.id ?? 0,
                                texto: entrada.value.text.trim(),
                                correta: entrada.key == correta,
                                ordem: entrada.key + 1,
                              ),
                            )
                            .toList();

                        final sucesso = questao == null
                            ? await widget.controlador.adicionarQuestao(
                                moduloId: widget.modulo.id,
                                pergunta: pergunta.text.trim(),
                                explicacao: explicacao.text.trim(),
                                alternativas: dados,
                              )
                            : await widget.controlador.salvarEdicaoQuestao(
                                QuestaoAdmin(
                                  id: questao.id,
                                  moduloId: questao.moduloId,
                                  pergunta: pergunta.text.trim(),
                                  explicacao: explicacao.text.trim(),
                                  ordem: questao.ordem,
                                  alternativas: dados,
                                  ativo: questao.ativo,
                                ),
                              );

                        if (!dialogContext.mounted) return;
                        if (sucesso) {
                          Navigator.of(dialogContext).pop(true);
                        } else {
                          setDialogState(() {
                            salvando = false;
                            erro =
                                widget.controlador.erro ??
                                'Não foi possível salvar a questão.';
                          });
                          widget.controlador.limparErro();
                        }
                      },
                child: salvando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        questao == null ? 'Criar' : 'Salvar',
                        style: const TextStyle(fontSize: 15),
                      ),
              ),
            ],
          ),
        );
      },
    );

    await WidgetsBinding.instance.endOfFrame;
    pergunta.dispose();
    explicacao.dispose();
    for (final alternativa in alternativas) {
      alternativa.dispose();
    }

    if (resultado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            questao == null
                ? 'Questão criada com sucesso.'
                : 'Questão atualizada com sucesso.',
            style: const TextStyle(fontSize: 15),
          ),
        ),
      );
    }
  }

  Future<void> _excluirQuestao(QuestaoAdmin questao) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Excluir questão?', style: TextStyle(fontSize: 20)),
        content: const Text(
          'A questão e suas alternativas serão removidas do módulo.',
          style: TextStyle(fontSize: 16, height: 1.35),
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
    if (confirmar != true || !mounted) return;

    setState(() => _salvando = true);
    final sucesso = await widget.controlador.removerQuestao(questao);
    if (!mounted) return;
    setState(() => _salvando = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sucesso
              ? 'Questão excluída com sucesso.'
              : (widget.controlador.erro ??
                    'Não foi possível excluir a questão.'),
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
    if (!sucesso) widget.controlador.limparErro();
  }

  Widget _licoes() {
    final licoes = widget.controlador.licoes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Lições do módulo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _salvando ? null : _criarLicao,
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Nova lição'),
              style: TextButton.styleFrom(
                foregroundColor: _Cores.azul,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _conteudoLicoes(licoes),
      ],
    );
  }

  Widget _conteudoLicoes(List<LicaoAdmin> licoes) {
    if (widget.controlador.carregando && licoes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(36),
        child: Center(child: CircularProgressIndicator(color: _Cores.azul)),
      );
    }

    if (licoes.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _Cores.cartao,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Cores.borda),
        ),
        child: const Column(
          children: [
            Icon(Icons.menu_book_outlined, color: _Cores.azul, size: 34),
            SizedBox(height: 10),
            Text(
              'Este módulo ainda não possui lições.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _Cores.textoSecundario),
            ),
          ],
        ),
      );
    }

    return Column(children: licoes.map(_cartaoLicao).toList());
  }

  Widget _cartaoLicao(LicaoAdmin licao) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _Cores.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _rotulo('TÍTULO'),
          const SizedBox(height: 7),
          Text(
            licao.titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _rotulo('CONTEÚDO'),
          const SizedBox(height: 7),
          Text(
            licao.conteudo,
            maxLines: 9,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: _Cores.borda, height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _salvando ? null : () => _editarLicao(licao),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Editar lição'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _Cores.azul,
                    side: BorderSide(color: _Cores.azul.withValues(alpha: .35)),
                    minimumSize: const Size.fromHeight(32),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                    textStyle: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _salvando ? null : () => _excluirLicao(licao),
                icon: const Icon(Icons.delete_outline, size: 18),
                color: _Cores.vermelho,
                style: IconButton.styleFrom(
                  backgroundColor: _Cores.vermelho.withValues(alpha: .08),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _criarLicao() async {
    final titulo = TextEditingController();
    final conteudo = TextEditingController();
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        var salvando = false;
        String? erro;

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: _Cores.cartao,
            title: const Text('Nova lição', style: TextStyle(fontSize: 20)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titulo,
                    enabled: !salvando,
                    maxLength: 150,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: _decoracao('Título da lição'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: conteudo,
                    enabled: !salvando,
                    maxLines: 7,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: _decoracao('Conteúdo da lição'),
                  ),
                  if (erro != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      erro!,
                      style: const TextStyle(
                        color: _Cores.vermelho,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: salvando
                    ? null
                    : () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
              ),
              FilledButton(
                onPressed: salvando
                    ? null
                    : () async {
                        if (titulo.text.trim().isEmpty ||
                            conteudo.text.trim().isEmpty) {
                          setDialogState(
                            () => erro = 'Preencha o título e o conteúdo.',
                          );
                          return;
                        }

                        setDialogState(() {
                          salvando = true;
                          erro = null;
                        });

                        final sucesso = await widget.controlador.adicionarLicao(
                          moduloId: widget.modulo.id,
                          titulo: titulo.text.trim(),
                          conteudo: conteudo.text.trim(),
                        );

                        if (!dialogContext.mounted) return;
                        if (sucesso) {
                          Navigator.of(dialogContext).pop(true);
                        } else {
                          setDialogState(() {
                            salvando = false;
                            erro =
                                widget.controlador.erro ??
                                'Não foi possível criar a lição.';
                          });
                          widget.controlador.limparErro();
                        }
                      },
                child: salvando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Criar', style: TextStyle(fontSize: 15)),
              ),
            ],
          ),
        );
      },
    );
    await WidgetsBinding.instance.endOfFrame;
    titulo.dispose();
    conteudo.dispose();

    if (resultado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lição criada com sucesso.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
    }
  }

  Future<void> _editarLicao(LicaoAdmin licao) async {
    final titulo = TextEditingController(text: licao.titulo);
    final conteudo = TextEditingController(text: licao.conteudo);
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Editar lição', style: TextStyle(fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titulo,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: _decoracao('Título'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: conteudo,
              maxLines: 6,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: _decoracao('Conteúdo'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            onPressed: () async {
              if (titulo.text.trim().isEmpty || conteudo.text.trim().isEmpty) {
                return;
              }
              final sucesso = await widget.controlador.salvarEdicaoLicao(
                LicaoAdmin(
                  id: licao.id,
                  moduloId: licao.moduloId,
                  titulo: titulo.text.trim(),
                  conteudo: conteudo.text.trim(),
                  ativo: licao.ativo,
                ),
              );
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop(sucesso);
              }
            },
            child: const Text('Salvar', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
    await WidgetsBinding.instance.endOfFrame;
    titulo.dispose();
    conteudo.dispose();
    if (resultado == false && mounted && widget.controlador.erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controlador.erro!,
            style: const TextStyle(fontSize: 15),
          ),
        ),
      );
      widget.controlador.limparErro();
    }
  }

  Future<void> _excluirLicao(LicaoAdmin licao) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Excluir lição?'),
        content: Text('A lição “${licao.titulo}” será desativada.'),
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
    if (confirmou != true) return;

    final sucesso = await widget.controlador.removerLicao(licao);
    if (!mounted || sucesso) return;
    final mensagem = widget.controlador.erro ?? 'Não foi possível excluir.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem, style: const TextStyle(fontSize: 15))),
    );
    widget.controlador.limparErro();
  }

  Widget _rotulo(String texto) {
    return Text(
      texto,
      style: const TextStyle(
        color: _Cores.textoSecundario,
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: .8,
      ),
    );
  }

  Widget _botaoIcone(String valor) {
    final selecionado = _icone == valor;
    final cor = _corAtual;

    return InkWell(
      onTap: _salvando ? null : () => setState(() => _icone = valor),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: _Cores.cartao,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selecionado ? cor : _Cores.borda,
            width: selecionado ? 1.5 : 1,
          ),
        ),
        child: Icon(
          _iconeMaterial(valor),
          color: selecionado ? cor : _Cores.textoSecundario,
          size: 18,
        ),
      ),
    );
  }

  Widget _botaoCor(String valor) {
    final cor = _converterCor(valor);
    final selecionada = _cor.toUpperCase() == valor.toUpperCase();

    return InkWell(
      onTap: _salvando ? null : () => setState(() => _cor = valor),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 38,
        height: 38,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selecionada ? _Cores.azul : Colors.transparent,
            width: 2,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          child: selecionada
              ? const Icon(Icons.check, color: Colors.white, size: 17)
              : null,
        ),
      ),
    );
  }

  Color get _corAtual => _converterCor(_cor);

  InputDecoration _decoracao(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _Cores.textoSecundario, fontSize: 15),
      filled: true,
      fillColor: _Cores.cartao,
      border: _borda(),
      enabledBorder: _borda(),
      focusedBorder: _borda(cor: _Cores.azul),
    );
  }

  OutlineInputBorder _borda({Color cor = _Cores.borda}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: cor),
    );
  }
}

Color _converterCor(String valor) {
  final hex = valor.replaceFirst('#', '');
  final completo = hex.length == 6 ? 'FF$hex' : hex;
  return Color(int.tryParse(completo, radix: 16) ?? 0xFF0066FF);
}

IconData _iconeMaterial(String valor) {
  switch (valor) {
    case 'lock-keyhole':
    case 'lock':
      return Icons.lock_outline;
    case 'shield-check':
      return Icons.security_outlined;
    case 'mail-warning':
      return Icons.mark_email_unread_outlined;
    case 'wifi':
      return Icons.wifi;
    case 'bug':
      return Icons.bug_report_outlined;
    case 'eye':
      return Icons.visibility_outlined;
    case 'book':
      return Icons.menu_book_outlined;
    case 'globe':
      return Icons.language;
    case 'puzzle':
      return Icons.extension_outlined;
    case 'warning':
      return Icons.warning_amber_outlined;
    case 'key':
      return Icons.key_outlined;
    case 'mail':
      return Icons.mail_outline;
    case 'laptop':
      return Icons.laptop_outlined;
    case 'fingerprint':
      return Icons.fingerprint;
    case 'phone':
      return Icons.phone_android_outlined;
    case 'target':
      return Icons.gps_fixed;
    default:
      return Icons.shield_outlined;
  }
}

abstract final class _Cores {
  static const fundo = Color(0xFF0F1117);
  static const cartao = Color(0xFF1E2430);
  static const borda = Color(0xFF2B3445);
  static const azul = Color(0xFF0066FF);
  static const vermelho = Color(0xFFFF5C70);
  static const textoSecundario = Color(0xFFAEB7C6);
}
