import 'package:flutter/foundation.dart';

/// Endereço da API.
///
/// Pode ser definido na execução, sem mudar o código:
///   flutter run --dart-define=API_URL=http://192.168.0.10:8000
///
/// Sem esse valor, usa 10.0.2.2 no emulador Android (que é o "localhost" do
/// computador visto de dentro do emulador) e 127.0.0.1 nas outras plataformas.
String get apiBaseUrl {
  const definida = String.fromEnvironment('API_URL');
  if (definida.isNotEmpty) return definida;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://127.0.0.1:8000';
}
