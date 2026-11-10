import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/formatos.dart';
import '../../models/aula.dart';
import '../../widgets/formularios.dart';

/// Categorias oferecidas no Figma.
const categoriasAula = [
  'Yoga',
  'Spinning',
  'CrossFit',
  'Pilates',
  'Funcional',
  'Natação',
  'Musculação',
  'Dança',
];

/// Formulário de aula. Serve para criar (inicial == null) e para editar.
/// O instrutor é sempre o colaborador logado e não pode ser trocado.
class AulaFormulario extends StatefulWidget {
  const AulaFormulario({
    super.key,
    this.inicial,
    required this.instrutor,
    required this.aoSalvar,
    required this.textoBotao,
  });

  final Aula? inicial;
  final String instrutor;
  final Future<void> Function(AulaForm form) aoSalvar;
  final String textoBotao;

  @override
  State<AulaFormulario> createState() => _AulaFormularioState();
}

class _AulaFormularioState extends State<AulaFormulario> {
  var _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _local = TextEditingController();
  final _duracao = TextEditingController();
  final _vagas = TextEditingController();
  final _dataTexto = TextEditingController();
  final _horaTexto = TextEditingController();
  String? _categoria;
  DateTime? _data;
  TimeOfDay? _hora;
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _preencher(widget.inicial);
  }

  void _preencher(Aula? a) {
    _nome.text = a?.nome ?? '';
    _descricao.text = a?.descricao ?? '';
    _local.text = a?.local ?? '';
    _duracao.text = '${a?.duracaoMin ?? 60}';
    _vagas.text = '${a?.vagas ?? 10}';
    _categoria = a == null ? null : _categoriaDaLista(a.categoria);
    _definirData(a?.dataHora);
    _definirHora(a == null ? null : TimeOfDay.fromDateTime(a.dataHora));
  }

  /// Casa "yoga" com "Yoga". Categoria fora da lista é mantida como está.
  static String _categoriaDaLista(String valor) => categoriasAula.firstWhere(
    (c) => c.toLowerCase() == valor.toLowerCase(),
    orElse: () => valor,
  );

  void _definirData(DateTime? d) {
    _data = d == null ? null : Formatos.soDia(d);
    _dataTexto.text = d == null ? '' : Formatos.data(d);
  }

  void _definirHora(TimeOfDay? h) {
    _hora = h;
    _horaTexto.text = h == null
        ? ''
        : '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    for (final c in [
      _nome,
      _descricao,
      _local,
      _duracao,
      _vagas,
      _dataTexto,
      _horaTexto,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = Formatos.soDia(DateTime.now());
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data ?? hoje,
      firstDate: _data != null && _data!.isBefore(hoje) ? _data! : hoje,
      lastDate: hoje.add(const Duration(days: 365)),
      helpText: 'Data da aula',
    );
    if (escolhida != null) setState(() => _definirData(escolhida));
  }

  Future<void> _escolherHora() async {
    final escolhida = await showTimePicker(
      context: context,
      initialTime: _hora ?? const TimeOfDay(hour: 18, minute: 0),
      helpText: 'Horário da aula',
    );
    if (escolhida != null) setState(() => _definirHora(escolhida));
  }

  Future<void> _salvar() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final form = AulaForm(
      nome: _nome.text.trim(),
      descricao: _descricao.text.trim().isEmpty ? null : _descricao.text.trim(),
      categoria: _categoria!,
      dataHora: DateTime(
        _data!.year,
        _data!.month,
        _data!.day,
        _hora!.hour,
        _hora!.minute,
      ),
      duracaoMin: int.parse(_duracao.text.trim()),
      local: _local.text.trim(),
      vagas: int.parse(_vagas.text.trim()),
    );
    try {
      await widget.aoSalvar(form);
      if (mounted && widget.inicial == null) {
        // Nova chave recria os campos; reset() apagaria os valores padrão.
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
    final categorias = [
      ...categoriasAula,
      if (_categoria != null && !categoriasAula.contains(_categoria))
        _categoria!,
    ];

    Widget par(Widget a, Widget b) => LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 480
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: a),
                const SizedBox(width: 12),
                Expanded(child: b),
              ],
            )
          : Column(children: [a, const SizedBox(height: 16), b]),
    );

    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          par(
            TextFormField(
              controller: _nome,
              decoration: const InputDecoration(
                labelText: 'Nome da atividade *',
                hintText: 'Ex.: Yoga Flow',
              ),
              validator: (v) => obrigatorio(v, 'Informe o nome.'),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey('categoria-$_categoria'),
              initialValue: _categoria,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoria *'),
              hint: const Text('Selecione uma categoria'),
              items: [
                for (final c in categorias)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _categoria = v),
              validator: (v) => v == null ? 'Escolha a categoria.' : null,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _descricao,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Descrição',
              hintText: 'Descreva a atividade...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          par(
            TextFormField(
              controller: _dataTexto,
              readOnly: true,
              onTap: _escolherData,
              decoration: const InputDecoration(
                labelText: 'Data *',
                suffixIcon: Icon(Icons.calendar_today_outlined),
              ),
              validator: (_) => _data == null ? 'Escolha a data.' : null,
            ),
            TextFormField(
              controller: _horaTexto,
              readOnly: true,
              onTap: _escolherHora,
              decoration: const InputDecoration(
                labelText: 'Horário *',
                suffixIcon: Icon(Icons.schedule),
              ),
              validator: (_) => _hora == null ? 'Escolha o horário.' : null,
            ),
          ),
          const SizedBox(height: 16),
          par(
            TextFormField(
              controller: _duracao,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Duração (minutos) *',
              ),
              validator: (v) => inteiroEntre(v, 1, 600, 'a duração'),
            ),
            TextFormField(
              controller: _vagas,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Vagas *'),
              validator: (v) => inteiroEntre(v, 1, 1000, 'as vagas'),
            ),
          ),
          const SizedBox(height: 16),
          par(
            TextFormField(
              controller: _local,
              decoration: const InputDecoration(
                labelText: 'Local *',
                hintText: 'Ex.: Sala 1, Piscina',
              ),
              validator: (v) => obrigatorio(v, 'Informe o local.'),
            ),
            TextFormField(
              initialValue: widget.instrutor,
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'Instrutor',
                helperText: 'Você é o instrutor desta aula',
              ),
            ),
          ),
          const SizedBox(height: 24),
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
