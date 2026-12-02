import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Card com título e descrição que envolve um formulário (padrão do Figma).
class CardFormulario extends StatelessWidget {
  const CardFormulario({
    super.key,
    required this.titulo,
    this.descricao,
    required this.child,
  });

  final String titulo;
  final String? descricao;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              titulo,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (descricao != null) ...[
              const SizedBox(height: 4),
              Text(
                descricao!,
                style: const TextStyle(color: AppTheme.cinzaTexto),
              ),
            ],
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

/// Botão principal de envio com indicador de carregamento.
class BotaoEnviar extends StatelessWidget {
  const BotaoEnviar({
    super.key,
    required this.texto,
    required this.enviando,
    required this.aoPressionar,
  });

  final String texto;
  final bool enviando;
  final VoidCallback aoPressionar;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: enviando ? null : aoPressionar,
      child: enviando
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(texto),
    );
  }
}

/// Mensagem de erro do servidor dentro do formulário.
class ErroFormulario extends StatelessWidget {
  const ErroFormulario(this.mensagem, {super.key});

  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    if (mensagem == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        mensagem!,
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

/// Botões "Editar" e "Excluir" do rodapé dos cards.
class AcoesItem extends StatelessWidget {
  const AcoesItem({super.key, required this.aoEditar, required this.aoExcluir});

  final VoidCallback aoEditar;
  final VoidCallback aoExcluir;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton.icon(
          onPressed: aoEditar,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Editar'),
        ),
        const SizedBox(width: 4),
        TextButton.icon(
          onPressed: aoExcluir,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Excluir'),
        ),
      ],
    );
  }
}

/// Pergunta antes de excluir. Devolve true se o usuário confirmou.
Future<bool> confirmarExclusao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String textoConfirmar = 'Excluir',
  String textoVoltar = 'Cancelar',
}) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(textoVoltar),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return resposta ?? false;
}

/// Aviso rápido no rodapé da tela.
void mostrarAviso(BuildContext context, String mensagem, {bool erro = false}) {
  final cores = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? cores.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

String? obrigatorio(String? valor, String mensagem) =>
    (valor == null || valor.trim().isEmpty) ? mensagem : null;

/// Valida número inteiro entre [min] e [max].
String? inteiroEntre(String? valor, int min, int max, String campo) {
  final n = int.tryParse(valor?.trim() ?? '');
  if (n == null) return 'Informe $campo.';
  if (n < min || n > max) return 'Use um número entre $min e $max.';
  return null;
}
