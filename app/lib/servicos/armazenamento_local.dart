import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/usuario.dart';

class ArmazenamentoLocal {
  ArmazenamentoLocal([SharedPreferences? preferencias])
    : _preferencias = preferencias;

  static const _chaveToken = 'cybersafe.auth.token';
  static const _chaveUsuario = 'cybersafe.auth.usuario';

  SharedPreferences? _preferencias;

  Future<SharedPreferences> get _instancia async {
    return _preferencias ??= await SharedPreferences.getInstance();
  }

  Future<void> salvarSessao({
    required String token,
    required Usuario usuario,
  }) async {
    final preferencias = await _instancia;
    await preferencias.setString(_chaveToken, token);
    await preferencias.setString(_chaveUsuario, jsonEncode(usuario.toJson()));
  }

  Future<String?> obterToken() async {
    final preferencias = await _instancia;
    final token = preferencias.getString(_chaveToken)?.trim();
    return token == null || token.isEmpty ? null : token;
  }

  Future<Usuario?> obterUsuario() async {
    final preferencias = await _instancia;
    final valor = preferencias.getString(_chaveUsuario);

    if (valor == null || valor.trim().isEmpty) return null;

    try {
      final dados = jsonDecode(valor);
      if (dados is! Map<String, dynamic>) return null;
      return Usuario.fromJson(dados);
    } catch (_) {
      await limparUsuario();
      return null;
    }
  }

  Future<bool> temSessao() async {
    final token = await obterToken();
    return token != null;
  }

  Future<void> atualizarUsuario(Usuario usuario) async {
    final preferencias = await _instancia;
    await preferencias.setString(_chaveUsuario, jsonEncode(usuario.toJson()));
  }

  Future<void> limparUsuario() async {
    final preferencias = await _instancia;
    await preferencias.remove(_chaveUsuario);
  }

  Future<void> limparSessao() async {
    final preferencias = await _instancia;
    await preferencias.remove(_chaveToken);
    await preferencias.remove(_chaveUsuario);
  }
}
