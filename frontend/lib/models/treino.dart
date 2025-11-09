// lib/models/treino.dart
class Treino {
  final int id;
  final String nome;
  final String objetivo;

  Treino({
    required this.id,
    required this.nome,
    required this.objetivo,
  });

  factory Treino.fromJson(Map<String, dynamic> json) {
    return Treino(
      id: json['id'],
      nome: json['nome'],
      objetivo: json['objetivo'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'objetivo': objetivo,
      };
}
