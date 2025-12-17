import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() => _loading = true);

    final result = await AuthService()
        .login(_userController.text, _passController.text);

    setState(() => _loading = false);

    if (result != null) {
      if (result.tipo == 'instrutor') {
        Navigator.pushReplacementNamed(context, '/home_instrutor');
      } else {
        Navigator.pushReplacementNamed(context, '/home_aluno');
      }
    } else {
      setState(() => _error = "Usuário ou senha inválidos");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(controller: _userController, decoration: const InputDecoration(labelText: "Usuário")),
            const SizedBox(height: 12),
            TextField(controller: _passController, obscureText: true, decoration: const InputDecoration(labelText: "Senha")),
            const SizedBox(height: 24),
            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(onPressed: _login, child: const Text("Entrar")),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ]
          ],
        ),
      ),
    );
  }
}
