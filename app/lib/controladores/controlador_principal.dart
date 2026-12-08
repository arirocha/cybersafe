import 'package:flutter/foundation.dart';

import '../apis/modulos_api.dart';
import '../modelos/modulo.dart';

class ControladorPrincipal extends ChangeNotifier {
  ControladorPrincipal({ModulosApi? api}) : _api = api ?? ModulosApi();

  final ModulosApi _api;

  List<Modulo> modulos = [];
  bool carregando = false;
  String? erro;
  String busca = '';

  Future<void> carregarModulos({String? novaBusca}) async {
    if (novaBusca != null) {
      busca = novaBusca;
    }

    carregando = true;
    erro = null;
    notifyListeners();

    try {
      modulos = await _api.listar(busca: busca);
    } catch (exception) {
      erro = 'Não foi possível carregar os módulos.';
      debugPrint('Erro ao carregar módulos: $exception');
    } finally {
      carregando = false;
      notifyListeners();
    }
  }
}
