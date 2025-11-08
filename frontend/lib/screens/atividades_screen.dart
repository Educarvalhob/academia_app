import 'package:flutter/material.dart';

class AtividadesScreen extends StatelessWidget {
  const AtividadesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Atividades")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Listagem de Atividades (em breve)"),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {},
              child: const Text("Cadastrar Atividade"),
            ),
          ],
        ),
      ),
    );
  }
}
