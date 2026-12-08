import 'package:flutter/material.dart';

import '../apis/admin_api.dart';
import '../controladores/controlador_admin.dart';
import '../modelos/usuario.dart';
import 'tela_admin_editar_modulo.dart';
import 'tela_admin_forum.dart';
import 'tela_admin_noticias.dart';
import 'tela_perfil.dart';

class TelaAdmin extends StatefulWidget {
  const TelaAdmin({
    super.key,
    required this.controlador,
    required this.api,
    required this.usuario,
    this.aoAlterarNome,
    this.aoAlterarSenha,
    this.aoExcluirConta,
    this.aoSair,
    this.aoEditarModulo,
    this.aoAbrirPerfil,
  });

  final ControladorAdmin controlador;
  final AdminApi api;
  final Usuario usuario;
  final AlterarNome? aoAlterarNome;
  final AlterarSenha? aoAlterarSenha;
  final ExcluirConta? aoExcluirConta;
  final SairDaConta? aoSair;
  final ValueChanged<ModuloAdmin>? aoEditarModulo;
  final VoidCallback? aoAbrirPerfil;

  @override
  State<TelaAdmin> createState() => _TelaAdminState();
}

class _TelaAdminState extends State<TelaAdmin> {
  final _campoBusca = TextEditingController();
  int _abaSelecionada = 0;

  @override
  void initState() {
    super.initState();
    widget.controlador.addListener(_atualizarTela);
    widget.controlador.carregarModulos();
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

  Future<void> _excluirModulo(ModuloAdmin modulo) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _Cores.cartao,
        title: const Text('Excluir módulo?', style: TextStyle(fontSize: 20)),
        content: Text(
          'O módulo “${modulo.titulo}” e seu conteúdo serão removidos.',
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

    if (confirmou != true) return;

    final sucesso = await widget.controlador.removerModulo(modulo);
    if (!mounted || sucesso) return;
    _mostrarErro();
  }

  Future<void> _editarModulo(ModuloAdmin modulo) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TelaAdminEditarModulo(
          controlador: widget.controlador,
          modulo: modulo,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _selecionarAba(int indice) {
    setState(() => _abaSelecionada = indice);
    if (indice == 3) {
      widget.aoAbrirPerfil?.call();
    }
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
    return Scaffold(
      backgroundColor: _Cores.fundo,
      body: SafeArea(
        child: _abaSelecionada == 0
            ? _conteudoModulos()
            : _abaSelecionada == 1
            ? TelaAdminNoticias(controlador: widget.controlador)
            : _abaSelecionada == 2
            ? TelaAdminForum(api: widget.api)
            : TelaPerfil(
                usuario: widget.usuario,
                aoAlterarNome: widget.aoAlterarNome,
                aoAlterarSenha: widget.aoAlterarSenha,
                aoExcluirConta: widget.aoExcluirConta,
                aoSair: widget.aoSair,
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _abaSelecionada,
        onDestinationSelected: _selecionarAba,
        backgroundColor: _Cores.cartao,
        indicatorColor: _Cores.azul.withValues(alpha: .18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 14)),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Conteúdos',
          ),
          NavigationDestination(
            icon: Icon(Icons.newspaper_outlined),
            selectedIcon: Icon(Icons.newspaper),
            label: 'Notícias',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: 'Fórum',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _conteudoModulos() {
    final modulos = widget.controlador.modulos;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      children: [
        const Text(
          'Conteúdos',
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
            fontSize: 15,
            fontWeight: FontWeight.bold,
            letterSpacing: .8,
          ),
        ),
        const SizedBox(height: 18),
        _resumos(),
        const SizedBox(height: 22),
        TextField(
          controller: _campoBusca,
          onChanged: (valor) =>
              widget.controlador.carregarModulos(busca: valor),
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            hintText: 'Pesquisar módulos...',
            hintStyle: const TextStyle(
              color: _Cores.textoSecundario,
              fontSize: 16,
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
        const Text(
          'MÓDULOS DE APRENDIZAGEM',
          style: TextStyle(
            color: _Cores.textoSecundario,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: .8,
          ),
        ),
        const SizedBox(height: 10),
        if (widget.controlador.carregando && modulos.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(child: CircularProgressIndicator(color: _Cores.azul)),
          )
        else if (modulos.isEmpty)
          _estadoVazio()
        else
          ...modulos.map(_cartaoModulo),
      ],
    );
  }

  Widget _resumos() {
    return Row(
      children: [
        Expanded(
          child: _Resumo(
            valor: '${widget.controlador.quantidadeModulos}',
            titulo: 'MÓDULOS',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Resumo(
            valor: '${widget.controlador.quantidadeLicoes}',
            titulo: 'LIÇÕES',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Resumo(
            valor: '${widget.controlador.quantidadeQuestoes}',
            titulo: 'QUESTÕES',
          ),
        ),
      ],
    );
  }

  Widget _cartaoModulo(ModuloAdmin modulo) {
    final cor = _corModulo(modulo.corDestaque);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _Cores.borda),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(_iconeModulo(modulo.icone), color: cor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modulo.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${modulo.questoes} questões • ${modulo.licoes} lições',
                      style: const TextStyle(
                        color: _Cores.textoSecundario,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _editarModulo(modulo),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cor,
                    side: BorderSide(color: cor),
                    minimumSize: const Size.fromHeight(32),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'LIÇÃO + QUIZ',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _AcaoModulo(
                icone: Icons.edit_outlined,
                cor: _Cores.textoSecundario,
                onTap: () => _editarModulo(modulo),
              ),
              const SizedBox(width: 8),
              _AcaoModulo(
                icone: Icons.delete_outline,
                cor: _Cores.vermelho,
                onTap: () => _excluirModulo(modulo),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _estadoVazio() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          const Icon(Icons.menu_book_outlined, color: _Cores.textoSecundario),
          const SizedBox(height: 8),
          const Text(
            'Nenhum módulo encontrado.',
            style: TextStyle(color: _Cores.textoSecundario, fontSize: 15),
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

class _Resumo extends StatelessWidget {
  const _Resumo({required this.valor, required this.titulo});

  final String valor;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _Cores.cartao,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _Cores.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            valor,
            style: const TextStyle(
              color: _Cores.azul,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            titulo,
            style: const TextStyle(
              color: _Cores.textoSecundario,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _AcaoModulo extends StatelessWidget {
  const _AcaoModulo({required this.icone, required this.cor, this.onTap});

  final IconData icone;
  final Color cor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Cores.cartaoMaisClaro,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 32,
          child: Icon(icone, color: cor, size: 17),
        ),
      ),
    );
  }
}

Color _corModulo(String valor) {
  final hex = valor.replaceFirst('#', '');
  final completo = hex.length == 6 ? 'FF$hex' : hex;
  return Color(int.tryParse(completo, radix: 16) ?? 0xFF0066FF);
}

IconData _iconeModulo(String valor) {
  switch (valor) {
    case 'lock-keyhole':
    case 'lock':
      return Icons.lock_outline;
    case 'mail-warning':
    case 'mail':
      return Icons.mark_email_unread_outlined;
    case 'wifi':
      return Icons.wifi;
    case 'bug':
      return Icons.bug_report_outlined;
    case 'eye':
      return Icons.visibility_off_outlined;
    case 'shield-check':
      return Icons.security_outlined;
    default:
      return Icons.shield_outlined;
  }
}

abstract final class _Cores {
  static const fundo = Color(0xFF0F1117);
  static const cartao = Color(0xFF1E2430);
  static const cartaoMaisClaro = Color(0xFF253044);
  static const borda = Color(0xFF2B3445);
  static const azul = Color(0xFF0066FF);
  static const vermelho = Color(0xFFFF5C70);
  static const textoSecundario = Color(0xFFAEB7C6);
}
