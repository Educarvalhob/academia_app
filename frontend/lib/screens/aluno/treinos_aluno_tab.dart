import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/lista_controller.dart';
import '../../models/treino.dart';
import '../../widgets/estados.dart';
import '../../widgets/layout.dart';
import '../../widgets/treino_card.dart';

/// Aba "Treinos" do aluno: treinos que os colaboradores criaram para ele.
class TreinosAlunoTab extends StatelessWidget {
  const TreinosAlunoTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TreinosAlunoController>();
    final nome = context.select<AuthController, String>(
      (c) => c.sessao?.nome.split(' ').first ?? '',
    );

    return AbaLista<Treino>(
      controller: controller,
      cabecalho: CabecalhoSecao(
        titulo: 'Meus Treinos',
        subtitulo: 'Olá, $nome! Aqui estão seus treinos cadastrados.',
      ),
      vazio: const EstadoVazio(
        icone: Icons.fitness_center,
        mensagem: 'Nenhum treino cadastrado ainda.',
        detalhe: 'Entre em contato com seu personal trainer.',
      ),
      conteudo: (treinos) => GradeResponsiva(
        children: [for (final t in treinos) TreinoCard(treino: t)],
      ),
    );
  }
}
