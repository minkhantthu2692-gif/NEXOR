import 'dart:convert';

import '../domain/ai_provider.dart';
import '../domain/ai_provider_gateway.dart';
import 'ai_http_transport.dart';

/// Provider API gateway that discovers models from each provider's live model
/// listing endpoint. No model catalog is hardcoded.
final class HttpAiProviderGateway implements AiProviderGateway {
  const HttpAiProviderGateway({
    AiHttpTransport transport = const IoAiHttpTransport(),
  }) : _transport = transport;

  final AiHttpTransport _transport;

  static const String _geminiModelsUrl =
      'https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000';
  static const String _openRouterKeyUrl = 'https://openrouter.ai/api/v1/key';
  static const String _openRouterModelsUrl =
      'https://openrouter.ai/api/v1/models';
  static const String _groqModelsUrl = 'https://api.groq.com/openai/v1/models';

  @override
  Future<List<AiDiscoveredModel>> discoverModels({
    required AiProvider provider,
    required String apiKey,
  }) async {
    if (apiKey.trim().isEmpty ||
        apiKey.contains('\r') ||
        apiKey.contains('\n')) {
      throw const AiProviderException(AiProviderErrorKind.unauthorized);
    }

    return switch (provider.type) {
      AiProviderType.gemini => _discoverGemini(apiKey),
      AiProviderType.openRouter => _discoverOpenRouter(apiKey),
      AiProviderType.groq => _discoverGroq(apiKey),
      AiProviderType.openAiCompatible =>
        _discoverOpenAiCompatible(provider, apiKey),
    };
  }

  Future<List<AiDiscoveredModel>> _discoverGemini(String apiKey) async {
    final response = await _transport.get(
      Uri.parse(_geminiModelsUrl),
      headers: <String, String>{'x-goog-api-key': apiKey},
    );
    final payload = _decodeSuccessObject(response);
    final models = payload['models'];
    if (models is! List<Object?>) {
      throw const AiProviderException(AiProviderErrorKind.invalidResponse);
    }
    final discovered = <String, AiDiscoveredModel>{};
    for (final item in models) {
      if (item is! Map<String, Object?>) {
        throw const AiProviderException(AiProviderErrorKind.invalidResponse);
      }
      final methods = item['supportedGenerationMethods'];
      if (methods is List<Object?> &&
          methods.isNotEmpty &&
          !methods.contains('generateContent')) {
        continue;
      }
      final rawName = item['name'];
      if (rawName is! String) {
        throw const AiProviderException(AiProviderErrorKind.invalidResponse);
      }
      final modelId = rawName.startsWith('models/')
          ? rawName.substring('models/'.length)
          : rawName;
      if (modelId.trim().isEmpty) {
        continue;
      }
      final displayName = item['displayName'];
      final model = AiDiscoveredModel(
        modelId: modelId,
        displayName: displayName is String ? displayName : null,
      );
      discovered.putIfAbsent(model.modelId, () => model);
    }
    return List<AiDiscoveredModel>.unmodifiable(discovered.values);
  }

  Future<List<AiDiscoveredModel>> _discoverOpenRouter(String apiKey) async {
    final headers = <String, String>{'Authorization': 'Bearer $apiKey'};
    final keyResponse = await _transport.get(
      Uri.parse(_openRouterKeyUrl),
      headers: headers,
    );
    _decodeSuccessObject(keyResponse);
    final modelsResponse = await _transport.get(
      Uri.parse(_openRouterModelsUrl),
      headers: headers,
    );
    final payload = _decodeSuccessObject(modelsResponse);
    return _parseOpenAiStyleModels(payload, displayNameFromName: true);
  }

  Future<List<AiDiscoveredModel>> _discoverGroq(String apiKey) async {
    final response = await _transport.get(
      Uri.parse(_groqModelsUrl),
      headers: <String, String>{'Authorization': 'Bearer $apiKey'},
    );
    final payload = _decodeSuccessObject(response);
    return _parseOpenAiStyleModels(payload);
  }

  Future<List<AiDiscoveredModel>> _discoverOpenAiCompatible(
    AiProvider provider,
    String apiKey,
  ) async {
    final baseUrl = provider.baseUrl;
    if (baseUrl == null) {
      throw const AiProviderException(AiProviderErrorKind.invalidResponse);
    }
    final response = await _transport.get(
      Uri.parse('$baseUrl/models'),
      headers: <String, String>{'Authorization': 'Bearer $apiKey'},
    );
    final payload = _decodeSuccessObject(response);
    return _parseOpenAiStyleModels(payload, displayNameFromName: true);
  }

  List<AiDiscoveredModel> _parseOpenAiStyleModels(
    Map<String, Object?> payload, {
    bool displayNameFromName = false,
  }) {
    final data = payload['data'];
    if (data is! List<Object?>) {
      throw const AiProviderException(AiProviderErrorKind.invalidResponse);
    }
    final discovered = <String, AiDiscoveredModel>{};
    for (final item in data) {
      if (item is! Map<String, Object?>) {
        throw const AiProviderException(AiProviderErrorKind.invalidResponse);
      }
      final rawId = item['id'];
      if (rawId is! String) {
        throw const AiProviderException(AiProviderErrorKind.invalidResponse);
      }
      if (rawId.trim().isEmpty) {
        continue;
      }
      final rawName = displayNameFromName ? item['name'] : null;
      final model = AiDiscoveredModel(
        modelId: rawId,
        displayName: rawName is String ? rawName : null,
      );
      discovered.putIfAbsent(model.modelId, () => model);
    }
    return List<AiDiscoveredModel>.unmodifiable(discovered.values);
  }

  Map<String, Object?> _decodeSuccessObject(AiHttpResponse response) {
    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw AiProviderException(
        _classifyStatus(status),
        statusCode: status,
      );
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AiProviderException(AiProviderErrorKind.invalidResponse);
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiProviderException(AiProviderErrorKind.invalidResponse);
    }
    return decoded;
  }

  AiProviderErrorKind _classifyStatus(int status) {
    if (status == 401 || status == 403) {
      return AiProviderErrorKind.unauthorized;
    }
    if (status == 404) {
      return AiProviderErrorKind.notFound;
    }
    if (status == 429) {
      return AiProviderErrorKind.rateLimited;
    }
    if (status >= 500) {
      return AiProviderErrorKind.server;
    }
    return AiProviderErrorKind.invalidResponse;
  }
}
