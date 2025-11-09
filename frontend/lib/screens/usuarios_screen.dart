import 'package:flutter/material.dart';
import '../services/usuario_service.dart';
import '../models/usuario.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final UsuarioService _usuarioService = UsuarioService();
  List<Usuario> usuarios = [];
  bool carregando = true;

  @override
  void initState() {
    super.initState();
    carregarUsuarios();
  }

  Future<void> carregarUsuarios() async {
    try {
      final lista = await _usuarioService.listarUsuarios();
      setState(() {
        usuarios = lista;
        carregando = false;
      });
    } catch (e) {
      print("Erro: $e");
      setState(() => carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Usuários")),
      body: carregando
          ? const Center(child: CircularProgressIndicator())
          : usuarios.isEmpty
              ? const Center(child: Text("Nenhum usuário encontrado"))
              : ListView.builder(
                  itemCount: usuarios.length,
                  itemBuilder: (context, index) {
                    final user = usuarios[index];
                    return ListTile(
                      title: Text(user.nome),
                      subtitle: Text(user.email),
                    );
                  },
                ),
    );
  }
}
