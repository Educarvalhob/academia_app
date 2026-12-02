import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../controllers/lista_controller.dart';
import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../models/treino.dart';
import '../../widgets/formularios.dart';

/// Formulário de treino: nome, descrição, aluno e lista de exercícios.
/// Serve para criar (inicial == null) e para editar. Na edição o aluno
/// aparece fixo: ele é escolhido na criação e o treino continua dele.
class TreinoFormulario extends StatefulWidget {
  const TreinoFormulario({
    super.key,
    this.inicial,
    required this.aoSalvar,
    required this.textoBotao,
  });

  final Treino? inicial;

  /// Envia para a API. Se lançar [ApiException], a mensagem aparece no form.
  final Future<void> Function(TreinoForm form) aoSalvar;
  final String textoBotao;

  @override
  State<TreinoFormulario> createState() => _TreinoFormularioState();
}

class _TreinoFormularioState extends State<TreinoFormulario> {
  // Trocar a chave recria todos os campos do formulário (usado para limpar).
  var _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  int? _alunoId;
  final _exercicios = <_CamposExercicio>[];
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _preencher(widget.inicial);
  }

  void _preencher(Treino? t) {
    _nome.text = t?.nome ?? '';
    _descricao.text = t?.descricao ?? '';
    _alunoId = t?.alunoId;
    _descartarDepois(List.of(_exercicios));
    _exercicios
      ..clear()
      ..addAll(
        t == null || t.exercicios.isEmpty
            ? [_CamposExercicio()]
            : t.exercicios.map(_CamposExercicio.de),
      );
  }

  /// Os campos ainda estão na tela neste quadro; descarta só depois.
  void _descartarDepois(List<_CamposExercicio> campos) {
    if (campos.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in campos) {
        c.dispose();
      }
    });
  }

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    for (final e in _exercicios) {
      e.dispose();
    }
    super.dispose();
  }

  void _adicionarExercicio() =>
      setState(() => _exercicios.add(_CamposExercicio()));

  void _removerExercicio(int i) {
    setState(() => _descartarDepois([_exercicios.removeAt(i)]));
  }

  Future<void> _salvar() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    if (_exercicios.isEmpty) {
      setState(() => _erro = 'Adicione pelo menos um exercício.');
      return;
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final form = TreinoForm(
      nome: _nome.text.trim(),
      descricao: _descricao.text.trim().isEmpty ? null : _descricao.text.trim(),
      // Na edição o aluno não é enviado: a API mantém o do treino.
      alunoId: widget.inicial == null ? _alunoId! : null,
      exercicios: [for (final e in _exercicios) e.paraExercicio()],
    );
    try {
      await widget.aoSalvar(form);
      // Criando: limpa o formulário para o próximo treino.
      if (mounted && widget.inicial == null) {
        setState(() {
          _preencher(null);
          _form = GlobalKey<FormState>();
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nome,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nome do treino *',
              hintText: 'Ex.: Treino A - Peito e Tríceps',
            ),
            validator: (v) => obrigatorio(v, 'Informe o nome do treino.'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descricao,
            maxLines: 3,
            minLines: 2,
            decoration: const InputDecoration(
              labelText: 'Descrição',
              hintText: 'Descrição do treino...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          if (widget.inicial == null)
            _SeletorAluno(
              valor: _alunoId,
              aoMudar: (id) => setState(() => _alunoId = id),
            )
          else
            TextFormField(
              initialValue: widget.inicial!.alunoNome,
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'Aluno',
                helperText: 'O aluno é definido na criação do treino',
              ),
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'Exercícios',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: _adicionarExercicio,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Adicionar exercício'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _exercicios.length; i++)
            _LinhaExercicio(
              key: ObjectKey(_exercicios[i]),
              numero: i + 1,
              campos: _exercicios[i],
              aoRemover: _exercicios.length > 1
                  ? () => _removerExercicio(i)
                  : null,
            ),
          const SizedBox(height: 8),
          ErroFormulario(_erro),
          BotaoEnviar(
            texto: widget.textoBotao,
            enviando: _enviando,
            aoPressionar: _salvar,
          ),
        ],
      ),
    );
  }
}

/// Dropdown de alunos, carregado de GET /usuarios?tipo=aluno.
class _SeletorAluno extends StatelessWidget {
  const _SeletorAluno({required this.valor, required this.aoMudar});

  final int? valor;
  final ValueChanged<int?> aoMudar;

  @override
  Widget build(BuildContext context) {
    final alunos = context.watch<AlunosController>();

    if (alunos.itens.isEmpty && alunos.erro != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              'Não foi possível carregar os alunos. ${alunos.erro}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          TextButton(
            onPressed: alunos.carregar,
            child: const Text('Tentar de novo'),
          ),
        ],
      );
    }

    final carregando = alunos.carregandoPrimeiraVez;
    // Se o aluno escolhido não está na lista (ex.: lista ainda carregando),
    // o dropdown fica sem seleção em vez de quebrar.
    final selecionado = alunos.itens.any((a) => a.id == valor) ? valor : null;

    return DropdownButtonFormField<int>(
      // Recria o campo quando a lista chega ou a seleção muda de fora
      // (ex.: ao editar um treino antes de os alunos carregarem).
      key: ValueKey('${alunos.itens.length}-$selecionado'),
      initialValue: selecionado,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Aluno *',
        hintText: carregando ? 'Carregando alunos...' : 'Selecione um aluno',
      ),
      items: [
        for (final a in alunos.itens)
          DropdownMenuItem(value: a.id, child: Text(a.nome)),
      ],
      onChanged: carregando ? null : aoMudar,
      validator: (v) => v == null ? 'Selecione o aluno.' : null,
    );
  }
}

/// Controladores de texto de um exercício do formulário.
class _CamposExercicio {
  _CamposExercicio({
    String nome = '',
    String series = '3',
    String repeticoes = '',
    String descanso = '60',
  }) : nome = TextEditingController(text: nome),
       series = TextEditingController(text: series),
       repeticoes = TextEditingController(text: repeticoes),
       descanso = TextEditingController(text: descanso);

  factory _CamposExercicio.de(Exercicio e) => _CamposExercicio(
    nome: e.nome,
    series: '${e.series}',
    repeticoes: e.repeticoes,
    descanso: e.descansoSeg?.toString() ?? '',
  );

  final TextEditingController nome;
  final TextEditingController series;
  final TextEditingController repeticoes;
  final TextEditingController descanso;

  Exercicio paraExercicio() => Exercicio(
    nome: nome.text.trim(),
    series: int.parse(series.text.trim()),
    repeticoes: repeticoes.text.trim(),
    descansoSeg: descanso.text.trim().isEmpty
        ? null
        : int.parse(descanso.text.trim()),
  );

  void dispose() {
    nome.dispose();
    series.dispose();
    repeticoes.dispose();
    descanso.dispose();
  }
}

class _LinhaExercicio extends StatelessWidget {
  const _LinhaExercicio({
    super.key,
    required this.numero,
    required this.campos,
    this.aoRemover,
  });

  final int numero;
  final _CamposExercicio campos;
  final VoidCallback? aoRemover;

  @override
  Widget build(BuildContext context) {
    final series = TextFormField(
      controller: campos.series,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(labelText: 'Séries *'),
      validator: (v) => inteiroEntre(v, 1, 20, 'séries'),
    );
    final repeticoes = TextFormField(
      controller: campos.repeticoes,
      decoration: const InputDecoration(
        labelText: 'Repetições *',
        hintText: 'Ex.: 8-12',
      ),
      validator: (v) => obrigatorio(v, 'Informe as repetições.'),
    );
    final descanso = TextFormField(
      controller: campos.descanso,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(
        labelText: 'Descanso (s)',
        hintText: 'Ex.: 60',
      ),
      // Opcional: vazio significa sem descanso definido.
      validator: (v) => (v ?? '').trim().isEmpty
          ? null
          : inteiroEntre(v, 0, 600, 'os segundos de descanso'),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.cinzaFundo,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.cinzaBorda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Exercício $numero',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              if (aoRemover != null)
                IconButton(
                  tooltip: 'Remover exercício $numero',
                  onPressed: aoRemover,
                  icon: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                )
              else
                // Mesma altura do botão, para o rótulo do campo não encostar.
                const SizedBox(height: 48),
            ],
          ),
          TextFormField(
            controller: campos.nome,
            decoration: const InputDecoration(
              labelText: 'Nome do exercício *',
              hintText: 'Ex.: Supino reto',
            ),
            validator: (v) => obrigatorio(v, 'Informe o exercício.'),
          ),
          const SizedBox(height: 12),
          // Três campos lado a lado; no celular bem estreito, quebram linha.
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 360
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: series),
                      const SizedBox(width: 8),
                      Expanded(child: repeticoes),
                      const SizedBox(width: 8),
                      Expanded(child: descanso),
                    ],
                  )
                : Column(
                    children: [
                      series,
                      const SizedBox(height: 12),
                      repeticoes,
                      const SizedBox(height: 12),
                      descanso,
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
