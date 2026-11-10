import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Erro da API já traduzido em uma mensagem para mostrar ao usuário.
class ApiException implements Exception {
  ApiException(this.mensagem, {this.status});

  final String mensagem;

  /// Código HTTP da resposta, ou null quando nem chegou ao servidor.
  final int? status;

  bool get semConexao => status == null;

  @override
  String toString() => mensagem;
}

/// Cliente HTTP único do app.
///
/// - Coloca o token (Authorization: Bearer) em toda chamada autenticada.
/// - Avisa [aoExpirarSessao] quando o servidor responde 401 a uma chamada
///   autenticada, para o app voltar ao login.
/// - Converte qualquer falha em [ApiException] com mensagem em português.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  String? token;
  void Function()? aoExpirarSessao;

  Future<dynamic> get(String caminho, {Map<String, String>? query}) =>
      _enviar('GET', caminho, query: query);

  Future<dynamic> post(String caminho, {Object? corpo}) =>
      _enviar('POST', caminho, corpo: corpo);

  Future<dynamic> put(String caminho, {Object? corpo}) =>
      _enviar('PUT', caminho, corpo: corpo);

  Future<dynamic> delete(String caminho) => _enviar('DELETE', caminho);

  /// POST em formato de formulário (usado só pelo login OAuth2).
  Future<dynamic> postForm(String caminho, Map<String, String> campos) =>
      _enviar('POST', caminho, form: campos);

  Future<dynamic> _enviar(
    String metodo,
    String caminho, {
    Map<String, String>? query,
    Object? corpo,
    Map<String, String>? form,
  }) async {
    final uri = Uri.parse('$baseUrl$caminho').replace(queryParameters: query);
    final request = http.Request(metodo, uri);
    request.headers['Accept'] = 'application/json';

    final autenticada = token != null;
    if (autenticada) request.headers['Authorization'] = 'Bearer $token';

    if (form != null) {
      request.bodyFields = form;
    } else if (corpo != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(corpo);
    }

    final http.Response resposta;
    try {
      final enviado = await _http.send(request).timeout(timeout);
      resposta = await http.Response.fromStream(enviado);
    } on TimeoutException {
      throw ApiException('O servidor demorou para responder. Tente novamente.');
    } catch (_) {
      throw ApiException(
        'Não foi possível conectar ao servidor. Verifique sua conexão.',
      );
    }

    final dados = _decodificar(resposta);
    if (resposta.statusCode >= 200 && resposta.statusCode < 300) return dados;

    if (resposta.statusCode == 401 && autenticada) {
      aoExpirarSessao?.call();
      throw ApiException('Sua sessão expirou. Entre novamente.', status: 401);
    }
    throw ApiException(
      _mensagemDeErro(resposta.statusCode, dados),
      status: resposta.statusCode,
    );
  }

  dynamic _decodificar(http.Response resposta) {
    if (resposta.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(resposta.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  /// Monta a mensagem a partir do `detail` do FastAPI.
  static String _mensagemDeErro(int status, dynamic dados) {
    final detalhe = dados is Map ? dados['detail'] : null;

    // Erros de regra da nossa API já vêm em português.
    if (detalhe is String && detalhe.isNotEmpty) return detalhe;

    // 422 de validação: lista de {loc, msg}. Indica o primeiro campo inválido.
    if (status == 422 && detalhe is List && detalhe.isNotEmpty) {
      final primeiro = detalhe.first;
      final loc = primeiro is Map ? primeiro['loc'] : null;
      final campo = loc is List && loc.isNotEmpty ? loc.last : null;
      if (campo is String) return 'Confira o campo "$campo".';
      return 'Alguns dados estão inválidos. Confira os campos.';
    }

    return switch (status) {
      400 || 422 => 'Alguns dados estão inválidos. Confira os campos.',
      401 => 'E-mail ou senha inválidos.',
      403 => 'Você não tem permissão para fazer isso.',
      404 => 'Não encontrado.',
      409 => 'Esse registro já existe.',
      >= 500 => 'Erro no servidor. Tente novamente em instantes.',
      _ => 'Algo deu errado (erro $status).',
    };
  }
}
