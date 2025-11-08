import 'package:flutter/material.dart';

class UsuariosScreen extends StatelessWidget {
  const UsuariosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Usuários")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Listagem de Usuários (em breve)"),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {},
              child: const Text("Adicionar Usuário"),
            ),
          ],
        ),
      ),
    );
  }
}
