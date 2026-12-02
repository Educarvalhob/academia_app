import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/lista_controller.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/formatos.dart';
import '../models/aula.dart';
import '../widgets/aula_card.dart';
import '../widgets/estados.dart';
import '../widgets/formularios.dart';
import '../widgets/layout.dart';
import 'colaborador/aula_formulario.dart';

/// Aba "Calendário": aulas de hoje em diante, agrupadas por dia.
/// O aluno se inscreve e cancela a inscrição; o colaborador cria, edita e
/// exclui as suas aulas.
class CalendarioTab extends StatelessWidget {
  const CalendarioTab({super.key});

  Future<void> _criar(BuildContext context, AulaForm form) async {
    final aula = await context.read<AulasController>().criar(form);
    if (context.mounted) {
      mostrarAviso(
        context,
        'Aula "${aula.nome}" agendada para ${Formatos.data(aula.dataHora)} '
        'às ${Formatos.hora(aula.dataHora)}.',
      );
    }
  }

  Future<void> _editar(
    BuildContext context,
    Aula aula,
    String instrutor,
  ) async {
    final controller = context.read<AulasController>();
    final salvo = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: controller,
          child: EditarAulaPage(aula: aula, instrutor: instrutor),
        ),
      ),
    );
    if (salvo == true && context.mounted) {
      mostrarAviso(context, 'Aula atualizada.');
    }
  }

  Future<void> _excluir(BuildContext context, Aula aula) async {
    final ok = await confirmarExclusao(
      context,
      titulo: 'Excluir aula?',
      mensagem:
          'A aula "${aula.nome}" de ${Formatos.data(aula.dataHora)} será '
          'removida do calendário. Essa ação não pode ser desfeita.',
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<AulasController>().excluir(aula.id);
      if (context.mounted) mostrarAviso(context, 'Aula excluída.');
    } on ApiException catch (e) {
      if (context.mounted) mostrarAviso(context, e.mensagem, erro: true);
    }
  }

  Future<void> _inscrever(BuildContext context, Aula aula) async {
    try {
      await context.read<AulasController>().inscrever(aula.id);
      if (context.mounted) {
        mostrarAviso(
          context,
          'Inscrição feita em "${aula.nome}", '
          '${Formatos.data(aula.dataHora)} às ${Formatos.hora(aula.dataHora)}.',
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) mostrarAviso(context, e.mensagem, erro: true);
    }
  }

  Future<void> _cancelarInscricao(BuildContext context, Aula aula) async {
    final ok = await confirmarExclusao(
      context,
      titulo: 'Cancelar inscrição?',
      mensagem:
          'Você vai sair da aula "${aula.nome}" e a vaga ficará livre '
          'para outro aluno.',
      textoConfirmar: 'Cancelar inscrição',
      textoVoltar: 'Voltar',
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<AulasController>().cancelarInscricao(aula.id);
      if (context.mounted) mostrarAviso(context, 'Inscrição cancelada.');
    } on ApiException catch (e) {
      if (context.mounted) mostrarAviso(context, e.mensagem, erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AulasController>();
    final sessao = context.watch<AuthController>().sessao;
    final colaborador = sessao?.ehColaborador ?? false;

    return AbaLista<Aula>(
      controller: controller,
      cabecalho: CabecalhoSecao(
        titulo: 'Calendário de Atividades',
        subtitulo: colaborador
            ? 'Gerencie as aulas e atividades públicas da academia.'
            : 'Confira as aulas e atividades públicas disponíveis na academia.',
      ),
      antesDaLista: colaborador
          ? _NovaAula(
              instrutor: sessao!.nome,
              aoSalvar: (form) => _criar(context, form),
            )
          : null,
      vazio: const EstadoVazio(
        icone: Icons.calendar_month,
        mensagem: 'Nenhuma atividade agendada no momento.',
      ),
      conteudo: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MapEntry(key: dia, value: aulas)
              in controller.porDia.entries) ...[
            _TituloDia(dia),
            GradeResponsiva(
              children: [
                for (final a in aulas)
                  AulaCard(
                    key: ValueKey(a.id),
                    aula: a,
                    acoes: colaborador
                        ? (a.instrutorId == sessao!.usuarioId
                              ? AcoesItem(
                                  aoEditar: () =>
                                      _editar(context, a, sessao.nome),
                                  aoExcluir: () => _excluir(context, a),
                                )
                              : null)
                        : BotaoInscricao(
                            aula: a,
                            ocupado: controller.alterandoInscricao(a.id),
                            aoInscrever: () => _inscrever(context, a),
                            aoCancelar: () => _cancelarInscricao(context, a),
                          ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }
}

/// Formulário de nova aula que abre e fecha, para não empurrar o
/// calendário para baixo no celular.
class _NovaAula extends StatefulWidget {
  const _NovaAula({required this.instrutor, required this.aoSalvar});

  final String instrutor;
  final Future<void> Function(AulaForm form) aoSalvar;

  @override
  State<_NovaAula> createState() => _NovaAulaState();
}

class _NovaAulaState extends State<_NovaAula> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    if (!_aberto) {
      return Align(
        alignment: Alignment.centerLeft,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => setState(() => _aberto = true),
          icon: const Icon(Icons.add),
          label: const Text('Cadastrar nova atividade'),
        ),
      );
    }
    return Stack(
      children: [
        CardFormulario(
          titulo: 'Cadastrar Nova Atividade',
          descricao: 'Adicione uma aula pública ao calendário da academia.',
          child: AulaFormulario(
            instrutor: widget.instrutor,
            textoBotao: 'Cadastrar atividade',
            aoSalvar: (form) async {
              await widget.aoSalvar(form);
              if (mounted) setState(() => _aberto = false);
            },
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            tooltip: 'Fechar formulário',
            onPressed: () => setState(() => _aberto = false),
            icon: const Icon(Icons.close),
          ),
        ),
      ],
    );
  }
}

/// Tela de edição de uma aula existente.
class EditarAulaPage extends StatelessWidget {
  const EditarAulaPage({
    super.key,
    required this.aula,
    required this.instrutor,
  });

  final Aula aula;
  final String instrutor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar aula')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: CardFormulario(
              titulo: aula.nome,
              descricao: 'Altere os dados e salve.',
              child: AulaFormulario(
                inicial: aula,
                instrutor: instrutor,
                textoBotao: 'Salvar alterações',
                aoSalvar: (form) async {
                  await context.read<AulasController>().atualizar(
                    aula.id,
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

class _TituloDia extends StatelessWidget {
  const _TituloDia(this.dia);

  final DateTime dia;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, size: 20, color: AppTheme.indigo600),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              Formatos.dia(dia),
              style: const TextStyle(
                color: AppTheme.indigo600,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão de inscrição do aluno no card da aula.
class BotaoInscricao extends StatelessWidget {
  const BotaoInscricao({
    super.key,
    required this.aula,
    required this.ocupado,
    required this.aoInscrever,
    required this.aoCancelar,
    this.agora,
  });

  final Aula aula;

  /// Relógio para os testes; por padrão, a hora do aparelho.
  final DateTime? agora;

  /// Inscrição ou cancelamento em andamento: trava o botão e mostra o giro.
  final bool ocupado;
  final VoidCallback aoInscrever;
  final VoidCallback aoCancelar;

  @override
  Widget build(BuildContext context) {
    const tamanho = Size.fromHeight(44);
    final girando = ocupado
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : null;

    if (aula.inscrito) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: tamanho,
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        onPressed: ocupado ? null : aoCancelar,
        icon: girando ?? const Icon(Icons.event_busy_outlined, size: 18),
        label: const Text('Cancelar inscrição'),
      );
    }
    final comecou = !aula.dataHora.isAfter(agora ?? DateTime.now());
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(minimumSize: tamanho),
      onPressed: ocupado || aula.lotada || comecou ? null : aoInscrever,
      icon: girando ?? const Icon(Icons.event_available_outlined, size: 18),
      label: Text(
        comecou
            ? 'Aula já começou'
            : aula.lotada
            ? 'Aula lotada'
            : 'Inscrever-se',
      ),
    );
  }
}
