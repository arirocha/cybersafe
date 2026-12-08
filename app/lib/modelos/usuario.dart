class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.progresso = 0,
    this.modulosConcluidos = 0,
    this.ehAdmin = false,
    this.ativo = true,
  });

  final int id;
  final String nome;
  final String email;
  final double progresso;
  final int modulosConcluidos;
  final bool ehAdmin;
  final bool ativo;

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: _intValue(json['id']),
      nome: _stringValue(json['nome'] ?? json['nome_completo']),
      email: _stringValue(json['email']),
      progresso: _doubleValue(json['progresso']),
      modulosConcluidos: _intValue(
        json['modulos_concluidos'] ?? json['modulosConcluidos'],
      ),
      ehAdmin: _boolValue(json['eh_admin'] ?? json['ehAdmin']),
      ativo: _boolValue(json['ativo'], padrao: true),
    );
  }

  Usuario copyWith({
    int? id,
    String? nome,
    String? email,
    double? progresso,
    int? modulosConcluidos,
    bool? ehAdmin,
    bool? ativo,
  }) {
    return Usuario(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      progresso: progresso ?? this.progresso,
      modulosConcluidos: modulosConcluidos ?? this.modulosConcluidos,
      ehAdmin: ehAdmin ?? this.ehAdmin,
      ativo: ativo ?? this.ativo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
      'progresso': progresso,
      'modulos_concluidos': modulosConcluidos,
      'eh_admin': ehAdmin,
      'ativo': ativo,
    };
  }
}

String _stringValue(Object? valor) {
  return valor?.toString().trim() ?? '';
}

int _intValue(Object? valor) {
  if (valor is int) return valor;
  if (valor is num) return valor.toInt();
  return int.tryParse(_stringValue(valor)) ?? 0;
}

double _doubleValue(Object? valor) {
  if (valor is double) return valor;
  if (valor is num) return valor.toDouble();
  return double.tryParse(_stringValue(valor)) ?? 0;
}

bool _boolValue(Object? valor, {bool padrao = false}) {
  if (valor is bool) return valor;
  if (valor is num) return valor != 0;

  final texto = _stringValue(valor).toLowerCase();
  if (texto == 'true' || texto == '1' || texto == 'sim') return true;
  if (texto == 'false' || texto == '0' || texto == 'nao' || texto == 'não') {
    return false;
  }
  return padrao;
}
