import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatos.dart';
import '../models/treino.dart';
import 'badges.dart';

/// Card de treino como no Figma: cabeçalho, autor, data e exercícios.
class TreinoCard extends StatelessWidget {
  const TreinoCard({
    super.key,
    required this.treino,
    this.mostrarAluno = false,
    this.acoes,
  });

  final Treino treino;

  /// Na visão do colaborador, mostra para qual aluno é o treino.
  final bool mostrarAluno;

  /// Botões extras no rodapé (editar/excluir, na fase 4).
  final Widget? acoes;

  @override
  Widget build(BuildContext context) {
    final qtd = treino.exercicios.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    treino.nome,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Etiqueta(
                  texto: qtd == 1 ? '1 exercício' : '$qtd exercícios',
                  fundo: AppTheme.indigo100,
                  cor: AppTheme.indigo700,
                ),
              ],
            ),
            if ((treino.descricao ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                treino.descricao!,
                style: const TextStyle(color: AppTheme.cinzaTexto),
              ),
            ],
            const SizedBox(height: 12),
            _Meta(
              icone: Icons.calendar_today_outlined,
              texto: 'Criado em ${Formatos.data(treino.criadoEm)}',
            ),
            if (mostrarAluno)
              _Meta(
                icone: Icons.school_outlined,
                texto: 'Aluno: ${treino.alunoNome}',
              ),
            _Meta(
              icone: Icons.person_outline,
              texto: 'Por: ${treino.colaboradorNome}',
            ),
            const SizedBox(height: 16),
            for (final ex in treino.exercicios) _LinhaExercicio(ex),
            if (acoes != null) ...[const Divider(height: 24), acoes!],
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icone, size: 16, color: AppTheme.cinzaTexto),
          const SizedBox(width: 6),
          Text(texto, style: const TextStyle(color: AppTheme.cinzaTexto)),
        ],
      ),
    );
  }
}

class _LinhaExercicio extends StatelessWidget {
  const _LinhaExercicio(this.ex);

  final Exercicio ex;

  @override
  Widget build(BuildContext context) {
    final series = ex.series == 1 ? '1 série' : '${ex.series} séries';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      decoration: const BoxDecoration(
        color: AppTheme.cinzaFundo,
        border: Border(left: BorderSide(color: Color(0xFF6366F1), width: 4)),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ex.nome,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  '$series • ${ex.repeticoes} repetições',
                  style: const TextStyle(color: AppTheme.cinzaTexto),
                ),
              ],
            ),
          ),
          if (ex.descansoSeg != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.schedule,
                  size: 16,
                  color: AppTheme.cinzaTexto,
                ),
                const SizedBox(width: 4),
                Text(
                  Formatos.descanso(ex.descansoSeg!),
                  semanticsLabel: 'Descanso de ${ex.descansoSeg} segundos',
                  style: const TextStyle(color: AppTheme.cinzaTexto),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
