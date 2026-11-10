import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/lista_controller.dart';
import '../../core/api_client.dart';
import '../../models/treino.dart';
import '../../widgets/estados.dart';
import '../../widgets/formularios.dart';
import '../../widgets/layout.dart';
import '../../widgets/treino_card.dart';
import 'treino_formulario.dart';

/// Aba "Cadastrar Treinos" do colaborador: formulário no topo e, abaixo,
/// os treinos já cadastrados, com editar e excluir nos que ele criou.
class TreinosColaboradorTab extends StatefulWidget {
  const TreinosColaboradorTab({super.key});

  @override
  State<TreinosColaboradorTab> createState() => _TreinosColaboradorTabState();
}

class _TreinosColaboradorTabState extends State<TreinosColaboradorTab> {
  /// Treino recém-criado: a tela rola até ele.
  int? _novoId;
  final _chaveNovo = GlobalKey();

  Future<void> _criar(TreinoForm form) async {
    final treinos = context.read<TreinosColaboradorController>();
    final treino = await treinos.criar(form);
    if (!mounted) return;
    setState(() => _novoId = treino.id);
    mostrarAviso(
      context,
      'Treino "${treino.nome}" criado para ${treino.alunoNome}.',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alvo = _chaveNovo.currentContext;
      if (alvo != null) {
        Scrollable.ensureVisible(
          alvo,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _editar(Treino treino) async {
    final salvo = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          // A nova tela fica fora da árvore da aba; repassa os controllers.
          providers: [
            ChangeNotifierProvider.value(
              value: context.read<TreinosColaboradorController>(),
            ),
            ChangeNotifierProvider.value(
              value: context.read<AlunosController>(),
            ),
          ],
          child: EditarTreinoPage(treino: treino),
        ),
      ),
    );
    if (salvo == true && mounted) mostrarAviso(context, 'Treino atualizado.');
  }

  Future<void> _excluir(Treino treino) async {
    final ok = await confirmarExclusao(
      context,
      titulo: 'Excluir treino?',
      mensagem:
          'O treino "${treino.nome}" de ${treino.alunoNome} será removido. '
          'Essa ação não pode ser desfeita.',
    );
    if (!ok || !mounted) return;
    try {
      await context.read<TreinosColaboradorController>().excluir(treino.id);
      if (mounted) mostrarAviso(context, 'Treino excluído.');
    } on ApiException catch (e) {
      if (mounted) mostrarAviso(context, e.mensagem, erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<TreinosColaboradorController>();
    final sessao = context.select<AuthController, (int, String)>(
      (c) => (c.sessao?.usuarioId ?? 0, c.sessao?.nome.split(' ').first ?? ''),
    );
    final (meuId, nome) = sessao;

    return AbaLista<Treino>(
      controller: controller,
      cabecalho: CabecalhoSecao(
        titulo: 'Área do Colaborador',
        subtitulo: 'Olá, $nome! Cadastre novos treinos para seus alunos.',
      ),
      antesDaLista: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardFormulario(
            titulo: 'Cadastrar Novo Treino',
            descricao:
                'Preencha as informações do treino e adicione os exercícios.',
            child: TreinoFormulario(
              aoSalvar: _criar,
              textoBotao: 'Cadastrar treino',
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Treinos Cadastrados',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ],
      ),
      vazio: const EstadoVazio(
        icone: Icons.fitness_center,
        mensagem: 'Nenhum treino cadastrado ainda.',
        detalhe: 'Use o formulário acima para criar o primeiro.',
      ),
      conteudo: (treinos) => GradeResponsiva(
        children: [
          for (final t in treinos)
            TreinoCard(
              key: t.id == _novoId ? _chaveNovo : ValueKey(t.id),
              treino: t,
              mostrarAluno: true,
              acoes: t.colaboradorId == meuId
                  ? AcoesItem(
                      aoEditar: () => _editar(t),
                      aoExcluir: () => _excluir(t),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

/// Tela de edição de um treino existente.
class EditarTreinoPage extends StatelessWidget {
  const EditarTreinoPage({super.key, required this.treino});

  final Treino treino;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar treino')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: CardFormulario(
              titulo: treino.nome,
              descricao: 'Altere os dados e salve.',
              child: TreinoFormulario(
                inicial: treino,
                textoBotao: 'Salvar alterações',
                aoSalvar: (form) async {
                  await context.read<TreinosColaboradorController>().atualizar(
                    treino.id,
                    form,
                  );
                  if (context.mounted) Navigator.of(context).pop(true);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
