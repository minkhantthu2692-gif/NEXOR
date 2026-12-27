import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_key_value_store.dart';
import 'package:universal_document_studio/core/storage/testing/in_memory_secret_store.dart';
import 'package:universal_document_studio/features/ai/application/ai_configuration_controller.dart';
import 'package:universal_document_studio/features/ai/data/ai_http_transport.dart';
import 'package:universal_document_studio/features/ai/data/key_value_ai_configuration_repository.dart';
import 'package:universal_document_studio/features/ai/domain/ai_model.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider_gateway.dart';
import 'package:universal_document_studio/features/translator/data/byok_translation_engine.dart';
import 'package:universal_document_studio/features/translator/domain/translation_engine.dart';

final class _NoopGateway implements AiProviderGateway {
  const _NoopGateway();

  @override
  Future<List<AiDiscoveredModel>> discoverModels({
    required AiProvider provider,
    required String apiKey,
  }) async {
    return const <AiDiscoveredModel>[];
  }
}

final class _FakePostTransport implements AiHttpPostTransport {
  _FakePostTransport(this.handler);

  final Future<AiHttpResponse> Function(
    Uri uri,
    Map<String, String> headers,
    String body,
  ) handler;
  Uri? lastUri;
  Map<String, String>? lastHeaders;
  String? lastBody;

  @override
  Future<AiHttpResponse> post(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
  }) {
    lastUri = uri;
    lastHeaders = headers;
    lastBody = body;
    return handler(uri, headers, body);
  }
}

final class _AiFixture {
  _AiFixture(this.controller, this.secretStore);

  final AiConfigurationController controller;
  final InMemorySecretStore secretStore;
}

Future<_AiFixture> _createFixture({
  AiProviderType type = AiProviderType.openAiCompatible,
  String? baseUrl = 'https://api.example.com/v1',
  String modelId = 'test-model',
}) async {
  final secretStore = InMemorySecretStore();
  final controller = AiConfigurationController(
    repository: KeyValueAiConfigurationRepository(InMemoryKeyValueStore()),
    secretStore: secretStore,
    providerGateway: const _NoopGateway(),
  );
  await controller.load();
  final provider = await controller.addProvider(type: type, baseUrl: baseUrl);
  await controller.addKey(
    providerId: provider!.id,
    secret: 'secret-key',
  );
  await controller.setDefaultModel(
    AiModelRef(providerId: provider.id, modelId: modelId),
  );
  return _AiFixture(controller, secretStore);
}

void main() {
  const request = TranslationEngineRequest(
    text: 'Hello',
    sourceLanguageName: null,
    targetLanguageName: 'Burmese',
    promptInstruction: 'Translate naturally.',
  );

  test('reports notConfigured when no translation model is configured',
      () async {
    final controller = AiConfigurationController(
      repository: KeyValueAiConfigurationRepository(InMemoryKeyValueStore()),
      secretStore: InMemorySecretStore(),
      providerGateway: const _NoopGateway(),
    );
    await controller.load();
    final engine = ByokTranslationEngine(
      aiConfigurationController: controller,
      transport: _FakePostTransport(
        (uri, headers, body) async => throw StateError('must not call'),
      ),
    );

    await expectLater(
      engine.translate(request),
      throwsA(
        isA<TranslationEngineException>().having(
          (error) => error.kind,
          'kind',
          TranslationEngineErrorKind.notConfigured,
        ),
      ),
    );
  });

  test('sends OpenAI-compatible chat completion requests and parses results',
      () async {
    final fixture = await _createFixture();
    final transport = _FakePostTransport(
      (uri, headers, body) async => AiHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object?>{
          'choices': <Object?>[
            <String, Object?>{
              'message': <String, Object?>{'content': '  မင်္ဂလာပါ  '},
            },
          ],
        }),
      ),
    );
    final engine = ByokTranslationEngine(
      aiConfigurationController: fixture.controller,
      transport: transport,
    );

    final result = await engine.translate(request);

    expect(result.translatedText, 'မင်္ဂလာပါ');
    expect(result.engineLabel, contains('test-model'));
    expect(
      transport.lastUri.toString(),
      'https://api.example.com/v1/chat/completions',
    );
    expect(transport.lastHeaders?['Authorization'], 'Bearer secret-key');
    final body = jsonDecode(transport.lastBody!) as Map<String, Object?>;
    expect(body['model'], 'test-model');
    final messages = body['messages']! as List<Object?>;
    expect((messages.first! as Map<String, Object?>)['role'], 'system');
    final systemContent =
        (messages.first! as Map<String, Object?>)['content'] as String;
    expect(systemContent, contains('Detect the source language'));
    expect(systemContent, contains('Burmese'));
    expect(systemContent, contains('Translate naturally.'));
    expect((messages.last! as Map<String, Object?>)['content'], 'Hello');
  });

  test('sends Gemini generateContent requests and parses candidate text',
      () async {
    final fixture = await _createFixture(
      type: AiProviderType.gemini,
      baseUrl: null,
      modelId: 'gemini-test',
    );
    final transport = _FakePostTransport(
      (uri, headers, body) async => AiHttpResponse(
        statusCode: 200,
        body: jsonEncode(<String, Object?>{
          'candidates': <Object?>[
            <String, Object?>{
              'content': <String, Object?>{
                'parts': <Object?>[
                  <String, Object?>{'text': 'Translated '},
                  <String, Object?>{'text': 'text'},
                ],
              },
            },
          ],
        }),
      ),
    );
    final engine = ByokTranslationEngine(
      aiConfigurationController: fixture.controller,
      transport: transport,
    );

    final result = await engine.translate(
      const TranslationEngineRequest(
        text: 'Hello',
        sourceLanguageName: 'English',
        targetLanguageName: 'Japanese',
        promptInstruction: 'Keep it short.',
      ),
    );

    expect(result.translatedText, 'Translated text');
    expect(
      transport.lastUri.toString(),
      'https://generativelanguage.googleapis.com/v1beta/models/'
      'gemini-test:generateContent',
    );
    expect(transport.lastHeaders?['x-goog-api-key'], 'secret-key');
    final body = jsonDecode(transport.lastBody!) as Map<String, Object?>;
    final systemInstruction =
        body['systemInstruction']! as Map<String, Object?>;
    final systemText = ((systemInstruction['parts']! as List<Object?>).single!
        as Map<String, Object?>)['text'] as String;
    expect(systemText, contains('The source language is English.'));
    expect(systemText, contains('Japanese'));
    expect(systemText, contains('Keep it short.'));
    final contents = body['contents']! as List<Object?>;
    final firstContent = contents.single! as Map<String, Object?>;
    final parts = firstContent['parts']! as List<Object?>;
    expect((parts.single! as Map<String, Object?>)['text'], 'Hello');
  });

  test('maps provider HTTP errors to typed non-secret failures', () async {
    final fixture = await _createFixture();
    final engine = ByokTranslationEngine(
      aiConfigurationController: fixture.controller,
      transport: _FakePostTransport(
        (uri, headers, body) async => const AiHttpResponse(
          statusCode: 401,
          body: '{}',
        ),
      ),
    );

    await expectLater(
      engine.translate(request),
      throwsA(
        isA<TranslationEngineException>()
            .having(
              (error) => error.kind,
              'kind',
              TranslationEngineErrorKind.unauthorized,
            )
            .having(
              (error) => error.message,
              'message',
              'The API key was rejected by the provider.',
            ),
      ),
    );
  });
}
