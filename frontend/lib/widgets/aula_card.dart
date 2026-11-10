import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/formatos.dart';
import '../models/aula.dart';
import 'badges.dart';
import 'layout.dart';

/// Card de aula do calendário, como no Figma.
class AulaCard extends StatelessWidget {
  const AulaCard({super.key, required this.aula, this.acoes});

  final Aula aula;

  /// Botões extras no rodapé (editar/excluir, na fase 4).
  final Widget? acoes;

  @override
  Widget build(BuildContext context) {
    final fim = aula.dataHora.add(Duration(minutes: aula.duracaoMin));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  aula.nome,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                BadgeCategoria(categoria: aula.categoria),
              ],
            ),
            if ((aula.descricao ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                aula.descricao!,
                style: const TextStyle(color: AppTheme.cinzaTexto),
              ),
            ],
            const SizedBox(height: 10),
            LinhaInfo(
              icone: Icons.schedule,
              texto:
                  '${Formatos.hora(aula.dataHora)} às ${Formatos.hora(fim)}'
                  ' • ${Formatos.duracao(aula.duracaoMin)}',
            ),
            LinhaInfo(icone: Icons.place_outlined, texto: aula.local),
            LinhaInfo(icone: Icons.person_outline, texto: aula.instrutorNome),
            const Divider(height: 24),
            Text(
              aula.vagas == 1 ? '1 vaga' : '${aula.vagas} vagas',
              style: const TextStyle(color: AppTheme.cinzaTexto),
            ),
            if (acoes != null) ...[const SizedBox(height: 8), acoes!],
          ],
        ),
      ),
    );
  }
}
