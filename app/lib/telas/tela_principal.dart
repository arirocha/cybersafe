import 'package:flutter/material.dart';

import '../apis/modulos_api.dart';
import '../componentes/cartao_modulo.dart';
import '../componentes/mensagem_erro.dart';
import '../controladores/controlador_principal.dart';
import '../modelos/modulo.dart';
import '../modelos/modulo_detalhado.dart';
import '../modelos/usuario.dart';
import 'tela_forum.dart';
import 'tela_licao.dart';
import 'tela_noticias.dart';
import 'tela_perfil.dart';

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({
    super.key,
    required this.usuario,
    this.token,
    this.aoAlterarNome,
    this.aoAlterarSenha,
    this.aoExcluirConta,
    this.aoSair,
  });

  final Usuario usuario;
  final String? token;
  final AlterarNome? aoAlterarNome;
  final AlterarSenha? aoAlterarSenha;
  final ExcluirConta? aoExcluirConta;
  final SairDaConta? aoSair;

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  final campoBusca = TextEditingController();
  final ModulosApi api = ModulosApi();

  late final ControladorPrincipal controlador;
  int indiceAba = 0;

  @override
  void initState() {
    super.initState();

    controlador = ControladorPrincipal();
    controlador.addListener(_atualizarTela);
    controlador.carregarModulos();
  }

  void _atualizarTela() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    controlador
      ..removeListener(_atualizarTela)
      ..dispose();

    campoBusca.dispose();
    super.dispose();
  }

  void _selecionarAba(int novaAba) {
    if (novaAba == indiceAba) {
      if (novaAba == 0) {
        controlador.carregarModulos();
      }
      return;
    }

    setState(() {
      indiceAba = novaAba;
    });
  }

  void _buscar() {
    controlador.carregarModulos(novaBusca: campoBusca.text);
  }

  Future<void> _abrirModulo(Modulo modulo) async {
    _mostrarCarregamento();

    try {
      final ModuloDetalhado moduloDetalhado = await api.obterPorId(modulo.id);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      if (moduloDetalhado.licoes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Este módulo ainda não possui lições.',
              style: TextStyle(fontSize: 15),
            ),
          ),
        );
        return;
      }

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TelaLicao(
            modulo: moduloDetalhado,
            indiceLicao: 0,
            token: widget.token,
          ),
        ),
      );
    } catch (exception) {
      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível abrir o módulo.',
            style: TextStyle(fontSize: 15),
          ),
        ),
      );

      debugPrint('Erro ao abrir módulo: $exception');
    }
  }

  void _mostrarCarregamento() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const Center(
          child: CircularProgressIndicator(color: Color(0xFF0066FF)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      body: IndexedStack(
        index: indiceAba,
        children: [
          _construirInicio(),
          TelaNoticias(token: widget.token, ativa: indiceAba == 1),
          TelaForum(
            token: widget.token,
            usuarioId: widget.usuario.id,
            ativa: indiceAba == 2,
          ),
          TelaPerfil(
            usuario: widget.usuario,
            aoAlterarNome: widget.aoAlterarNome,
            aoAlterarSenha: widget.aoAlterarSenha,
            aoExcluirConta: widget.aoExcluirConta,
            aoSair: widget.aoSair,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: indiceAba,
        onDestinationSelected: _selecionarAba,
        backgroundColor: const Color(0xFF1E2430),
        indicatorColor: const Color(0xFF0066FF).withValues(alpha: 0.18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 13)),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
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

  Widget _construirInicio() {
    final nomeUsuario = widget.usuario.nome.trim();
    final saudacao = nomeUsuario.isEmpty
        ? 'Olá, estudante'
        : 'Olá, $nomeUsuario';

    return Scaffold(
      backgroundColor: const Color(0xFF0F1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1117),
        elevation: 0,
        toolbarHeight: 72,
      ),
      body: RefreshIndicator(
        onRefresh: controlador.carregarModulos,
        color: const Color(0xFF0066FF),
        backgroundColor: const Color(0xFF1E2430),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            const Text.rich(
              TextSpan(
                text: 'Cyber',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  TextSpan(
                    text: 'Safe',
                    style: TextStyle(color: Color(0xFF0066FF), fontSize: 29),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              saudacao,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: campoBusca,
              onSubmitted: (_) => _buscar(),
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Pesquisar tópico ou lição...',
                hintStyle: const TextStyle(
                  color: Color(0xFFAEB7C6),
                  fontSize: 16,
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xFFAEB7C6)),
                suffixIcon: IconButton(
                  onPressed: _buscar,
                  icon: const Icon(
                    Icons.arrow_forward,
                    color: Color(0xFF0066FF),
                  ),
                ),
                filled: true,
                fillColor: const Color(0xFF1E2430),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Módulos',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${controlador.modulos.length} disponíveis',
                  style: const TextStyle(
                    color: Color(0xFFAEB7C6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _construirConteudoPrincipal(),
          ],
        ),
      ),
    );
  }

  Widget _construirConteudoPrincipal() {
    if (controlador.carregando) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF0066FF)),
        ),
      );
    }

    if (controlador.erro != null) {
      return MensagemErro(
        mensagem: controlador.erro!,
        tentarNovamente: controlador.carregarModulos,
      );
    }

    if (controlador.modulos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: Text(
            'Nenhum módulo encontrado.',
            style: TextStyle(color: Color(0xFFAEB7C6), fontSize: 14),
          ),
        ),
      );
    }

    return Column(
      children: controlador.modulos
          .map(
            (modulo) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CartaoModulo(
                modulo: modulo,
                aoTocar: () {
                  _abrirModulo(modulo);
                },
              ),
            ),
          )
          .toList(),
    );
  }
}
