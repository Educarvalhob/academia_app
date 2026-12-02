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

  /// Botões do rodapé: editar/excluir para o instrutor, inscrição para o aluno.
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
                if (aula.inscrito)
                  const Etiqueta(
                    texto: '✓ Inscrito',
                    fundo: Color(0xFFDCFCE7),
                    cor: Color(0xFF15803D),
                  ),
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
            _Vagas(aula: aula),
            if (acoes != null) ...[const SizedBox(height: 8), acoes!],
          ],
        ),
      ),
    );
  }
}

/// Vagas restantes, com destaque quando a aula está lotada ou quase.
class _Vagas extends StatelessWidget {
  const _Vagas({required this.aula});

  final Aula aula;

  @override
  Widget build(BuildContext context) {
    final String texto;
    final Color cor;
    if (aula.lotada) {
      texto = aula.vagas == 1
          ? 'Aula lotada • 1 de 1 vaga ocupada'
          : 'Aula lotada • ${aula.vagas} de ${aula.vagas} vagas ocupadas';
      cor = const Color(0xFFB91C1C);
    } else {
      final restantes = aula.vagasRestantes == 1
          ? '1 vaga disponível'
          : '${aula.vagasRestantes} vagas disponíveis';
      texto = '$restantes de ${aula.vagas}';
      cor = aula.vagasRestantes <= 3
          ? const Color(0xFFA16207)
          : AppTheme.cinzaTexto;
    }
    return Row(
      children: [
        Icon(Icons.group_outlined, size: 18, color: cor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(color: cor, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
