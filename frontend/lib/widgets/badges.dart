import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Etiqueta arredondada (fundo claro + texto escuro da mesma cor).
class Etiqueta extends StatelessWidget {
  const Etiqueta({
    super.key,
    required this.texto,
    required this.fundo,
    required this.cor,
  });

  final String texto;
  final Color fundo;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: TextStyle(color: cor, fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// Badge "Aluno" / "Colaborador" do cabeçalho.
class BadgePerfil extends StatelessWidget {
  const BadgePerfil({super.key, required this.rotulo});

  final String rotulo;

  @override
  Widget build(BuildContext context) => Etiqueta(
    texto: rotulo,
    fundo: AppTheme.indigo100,
    cor: AppTheme.indigo700,
  );
}

/// Badge da categoria da aula, com as cores do Figma
/// (pares Tailwind 100/700, contraste acima de 4.5:1).
class BadgeCategoria extends StatelessWidget {
  const BadgeCategoria({super.key, required this.categoria});

  final String categoria;

  static const _cores = <String, (Color fundo, Color texto)>{
    'yoga': (Color(0xFFF3E8FF), Color(0xFF7E22CE)), // roxo
    'spinning': (Color(0xFFFEF9C3), Color(0xFFA16207)), // amarelo
    'crossfit': (Color(0xFFFEE2E2), Color(0xFFB91C1C)), // vermelho
    'pilates': (Color(0xFFDCFCE7), Color(0xFF15803D)), // verde
    'funcional': (Color(0xFFDBEAFE), Color(0xFF1D4ED8)), // azul
    'natação': (Color(0xFFCFFAFE), Color(0xFF0E7490)), // ciano
  };
  static const _cinza = (Color(0xFFF3F4F6), Color(0xFF374151));

  /// Cores para uma categoria (cinza quando não é conhecida).
  static (Color fundo, Color texto) coresDe(String categoria) {
    var chave = categoria.trim().toLowerCase();
    if (chave == 'natacao') chave = 'natação';
    return _cores[chave] ?? _cinza;
  }

  @override
  Widget build(BuildContext context) {
    final (fundo, texto) = coresDe(categoria);
    final rotulo = categoria.isEmpty
        ? categoria
        : categoria[0].toUpperCase() + categoria.substring(1);
    return Etiqueta(texto: rotulo, fundo: fundo, cor: texto);
  }
}
