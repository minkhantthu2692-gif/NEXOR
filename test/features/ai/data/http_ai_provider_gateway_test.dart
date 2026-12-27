import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/ai/data/ai_http_transport.dart';
import 'package:universal_document_studio/features/ai/data/http_ai_provider_gateway.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider.dart';
import 'package:universal_document_studio/features/ai/domain/ai_provider_gateway.dart';

final class _RecordedRequest {
  const _RecordedRequest(this.uri, this.headers);

  final Uri uri;
  final Map<String, String> headers;
}

final class _FakeTransport implements AiHttpTransport {
  _FakeTransport(this.responses);

  final List<Object> responses;
  final List<_RecordedRequest> requests = <_RecordedRequest>[];

  @override
  Future<AiHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
  }) async {
    requests.add(_RecordedRequest(uri, Map<String, String>.of(headers)));
    final next = responses.removeAt(0);
    if (next is AiHttpResponse) {
      return next;
    }
    if (next is AiProviderException) {
      throw next;
    }
    if (next is Exception) {
      throw next;
    }
    return AiHttpResponse(statusCode: 200, body: next as String);
  }
}

AiProvider _provider(AiProviderType type, {String? baseUrl}) {
  return AiProvider(
    id: 'provider-1',
    type: type,
    label: 'Provider',
    baseUrl: baseUrl,
  );
}

void main() {
  group('HttpAiProviderGateway', () {
    test('discovers Gemini models dynamically and filters methods', () async {
      final transport = _FakeTransport(<Object>[
        const AiHttpResponse(
          statusCode: 200,
          body: '''
          {
            "models": [
              {
                "name": "models/gemini-pro",
                "displayName": "Gemini Pro",
                "supportedGenerationMethods": ["generateContent"]
              },
              {
                "name": "models/gemini-pro",
                "displayName": "Duplicate"
              },
              {
                "name": "models/embedding-only",
                "supportedGenerationMethods": ["embedContent"]
              },
              {
                "name": "models/gemini-flash",
                "supportedGenerationMethods": []
              }
            ]
          }
          ''',
        ),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      final models = await gateway.discoverModels(
        provider: _provider(AiProviderType.gemini),
        apiKey: 'gemini-secret',
      );

      expect(models, <AiDiscoveredModel>[
        AiDiscoveredModel(modelId: 'gemini-pro', displayName: 'Gemini Pro'),
        AiDiscoveredModel(modelId: 'gemini-flash'),
      ]);
      expect(transport.requests, hasLength(1));
      expect(
        transport.requests.single.uri.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000',
      );
      expect(
        transport.requests.single.headers,
        <String, String>{'x-goog-api-key': 'gemini-secret'},
      );
    });

    test('OpenRouter checks the key then lists models with a bearer token',
        () async {
      final transport = _FakeTransport(<Object>[
        const AiHttpResponse(statusCode: 200, body: '{"data": {}}'),
        const AiHttpResponse(
          statusCode: 200,
          body: '''
          {
            "data": [
              {"id": "vendor/model-a", "name": "Model A"},
              {"id": "vendor/model-a", "name": "Duplicate"},
              {"id": "vendor/model-b", "name": "  "}
            ]
          }
          ''',
        ),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      final models = await gateway.discoverModels(
        provider: _provider(AiProviderType.openRouter),
        apiKey: 'openrouter-secret',
      );

      expect(models, <AiDiscoveredModel>[
        AiDiscoveredModel(modelId: 'vendor/model-a', displayName: 'Model A'),
        AiDiscoveredModel(modelId: 'vendor/model-b'),
      ]);
      expect(
        transport.requests.map((request) => request.uri.toString()),
        <String>[
          'https://openrouter.ai/api/v1/key',
          'https://openrouter.ai/api/v1/models',
        ],
      );
      expect(
        transport.requests.map((request) => request.headers['Authorization']),
        <String>['Bearer openrouter-secret', 'Bearer openrouter-secret'],
      );
    });

    test('discovers Groq models from its OpenAI-compatible endpoint', () async {
      final transport = _FakeTransport(<Object>[
        const AiHttpResponse(
          statusCode: 200,
          body: '{"data":[{"id":"groq-model","name":"Ignored"}]}',
        ),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      final models = await gateway.discoverModels(
        provider: _provider(AiProviderType.groq),
        apiKey: 'groq-secret',
      );

      expect(models, <AiDiscoveredModel>[
        AiDiscoveredModel(modelId: 'groq-model'),
      ]);
      expect(
        transport.requests.single.uri.toString(),
        'https://api.groq.com/openai/v1/models',
      );
      expect(
        transport.requests.single.headers['Authorization'],
        'Bearer groq-secret',
      );
    });

    test('uses the configured base URL for OpenAI-compatible providers',
        () async {
      final transport = _FakeTransport(<Object>[
        const AiHttpResponse(
          statusCode: 200,
          body: '{"data":[{"id":"local-model","name":"Local Model"}]}',
        ),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      final models = await gateway.discoverModels(
        provider: _provider(
          AiProviderType.openAiCompatible,
          baseUrl: 'https://models.example.com/v1',
        ),
        apiKey: 'custom-secret',
      );

      expect(models, <AiDiscoveredModel>[
        AiDiscoveredModel(modelId: 'local-model', displayName: 'Local Model'),
      ]);
      expect(
        transport.requests.single.uri.toString(),
        'https://models.example.com/v1/models',
      );
      expect(
        transport.requests.single.headers['Authorization'],
        'Bearer custom-secret',
      );
    });

    test('rejects blank or newline-containing API keys without networking',
        () async {
      final transport = _FakeTransport(<Object>[]);
      final gateway = HttpAiProviderGateway(transport: transport);

      for (final key in <String>[
        '',
        '   ',
        'line\nbreak',
        'carriage\rreturn',
      ]) {
        await expectLater(
          gateway.discoverModels(
            provider: _provider(AiProviderType.gemini),
            apiKey: key,
          ),
          throwsA(
            isA<AiProviderException>().having(
              (error) => error.kind,
              'kind',
              AiProviderErrorKind.unauthorized,
            ),
          ),
        );
      }
      expect(transport.requests, isEmpty);
    });

    test('classifies non-success statuses without exposing response bodies',
        () async {
      final cases = <int, AiProviderErrorKind>{
        401: AiProviderErrorKind.unauthorized,
        403: AiProviderErrorKind.unauthorized,
        404: AiProviderErrorKind.notFound,
        429: AiProviderErrorKind.rateLimited,
        500: AiProviderErrorKind.server,
        503: AiProviderErrorKind.server,
        400: AiProviderErrorKind.invalidResponse,
      };
      for (final entry in cases.entries) {
        final transport = _FakeTransport(<Object>[
          AiHttpResponse(
            statusCode: entry.key,
            body: 'provider body with sensitive details',
          ),
        ]);
        final gateway = HttpAiProviderGateway(transport: transport);

        await expectLater(
          gateway.discoverModels(
            provider: _provider(AiProviderType.gemini),
            apiKey: 'secret',
          ),
          throwsA(
            isA<AiProviderException>()
                .having((error) => error.kind, 'kind', entry.value)
                .having(
                  (error) => error.statusCode,
                  'statusCode',
                  entry.key,
                )
                .having(
                  (error) => error.toString(),
                  'toString',
                  isNot(contains('sensitive details')),
                ),
          ),
        );
      }
    });

    test('rejects invalid JSON and unexpected response shapes', () async {
      final bodies = <String>[
        'not json',
        '[]',
        '{}',
        '{"models": "wrong"}',
        '{"models": [1]}',
        '{"models": [{"name": 1}]}',
        '{"data": "wrong"}',
        '{"data": [1]}',
        '{"data": [{"id": 1}]}',
      ];
      for (final body in bodies) {
        final transport = _FakeTransport(<Object>[
          AiHttpResponse(statusCode: 200, body: body),
        ]);
        final gateway = HttpAiProviderGateway(transport: transport);

        await expectLater(
          gateway.discoverModels(
            provider: _provider(AiProviderType.gemini),
            apiKey: 'secret',
          ),
          throwsA(
            isA<AiProviderException>().having(
              (error) => error.kind,
              'kind',
              AiProviderErrorKind.invalidResponse,
            ),
          ),
          reason: body,
        );
      }
    });

    test('skips blank model ids returned by providers', () async {
      final transport = _FakeTransport(<Object>[
        const AiHttpResponse(
          statusCode: 200,
          body: '{"models":[{"name":"models/"},{"name":"  "}]}',
        ),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      expect(
        await gateway.discoverModels(
          provider: _provider(AiProviderType.gemini),
          apiKey: 'secret',
        ),
        isEmpty,
      );
    });

    test('stops after a failed OpenRouter key check', () async {
      final transport = _FakeTransport(<Object>[
        const AiHttpResponse(statusCode: 401, body: '{}'),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      await expectLater(
        gateway.discoverModels(
          provider: _provider(AiProviderType.openRouter),
          apiKey: 'secret',
        ),
        throwsA(
          isA<AiProviderException>().having(
            (error) => error.kind,
            'kind',
            AiProviderErrorKind.unauthorized,
          ),
        ),
      );
      expect(transport.requests, hasLength(1));
    });

    test('propagates network failures', () async {
      final transport = _FakeTransport(<Object>[
        const AiProviderException(AiProviderErrorKind.network),
      ]);
      final gateway = HttpAiProviderGateway(transport: transport);

      await expectLater(
        gateway.discoverModels(
          provider: _provider(AiProviderType.groq),
          apiKey: 'secret',
        ),
        throwsA(
          isA<AiProviderException>().having(
            (error) => error.kind,
            'kind',
            AiProviderErrorKind.network,
          ),
        ),
      );
    });
  });
}
