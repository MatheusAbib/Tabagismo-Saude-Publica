class User {
  final int? id;
  final String nomeCompleto;
  final String? sexo;
  final DateTime? dataNascimento;
  final int? idade;
  final String email;
  final String senha;
  final String? cpf;
  final String? telefone;
  final String? tipoUsuario;

  User({
    this.id,
    required this.nomeCompleto,
    this.sexo,
    this.dataNascimento,
    this.idade,
    required this.email,
    required this.senha,
    this.cpf,
    this.telefone,
    this.tipoUsuario,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nomeCompleto': nomeCompleto,
      'sexo': sexo,
      'dataNascimento': dataNascimento?.toIso8601String(),
      'idade': idade,
      'email': email,
      'senha': senha,
      'cpf': cpf,
      'telefone': telefone,
      'tipoUsuario': tipoUsuario,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.tryParse(json['id']?.toString() ?? ''),
      nomeCompleto: json['nomeCompleto']?.toString() ?? '',
      sexo: json['sexo']?.toString(),
      dataNascimento: DateTime.tryParse(
        json['dataNascimento']?.toString() ?? '',
      ),
      idade: int.tryParse(json['idade']?.toString() ?? ''),
      email: json['email']?.toString() ?? '',
      senha: json['senha']?.toString() ?? '',
      cpf: json['cpf']?.toString(),
      telefone: json['telefone']?.toString(),
      tipoUsuario: json['tipo_usuario']?.toString(),
    );
  }
}
