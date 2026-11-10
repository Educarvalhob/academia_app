import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'core/config.dart';
import 'core/formatos.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/session_store.dart';
import 'widgets/estados.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Formatos.iniciar();
  final api = ApiClient(baseUrl: apiBaseUrl);
  final auth = AuthController(
    api: api,
    service: AuthService(api),
    store: SecureSessionStore(),
  )..iniciar();

  runApp(AcademiaApp(api: api, auth: auth));
}

class AcademiaApp extends StatelessWidget {
  const AcademiaApp({super.key, required this.api, required this.auth});

  final ApiClient api;
  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider<AuthController>.value(value: auth),
      ],
      child: MaterialApp(
        title: 'Meu Treino',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.claro,
        // Textos do Material (calendário, relógio, "Cancelar") em português.
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}

/// Decide a primeira tela: carregando, login ou área logada.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  EstadoAuth? _anterior;

  @override
  Widget build(BuildContext context) {
    final estado = context.select<AuthController, EstadoAuth>((c) => c.estado);

    // Ao entrar ou sair, fecha telas abertas por cima (ex.: cadastro).
    if (_anterior != null && _anterior != estado) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((rota) => rota.isFirst);
      });
    }
    _anterior = estado;

    return switch (estado) {
      EstadoAuth.iniciando => const Scaffold(body: CarregandoView()),
      EstadoAuth.deslogado => const LoginScreen(),
      EstadoAuth.logado => const AppShell(),
    };
  }
}
