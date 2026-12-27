import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/ai_provider_gateway.dart';

/// Raw HTTP response used by provider adapters.
final class AiHttpResponse {
  const AiHttpResponse({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;
}

/// Narrow HTTP GET transport so provider adapters can be tested without
/// network access.
abstract interface class AiHttpTransport {
  Future<AiHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
  });
}

/// Local `dart:io` HTTP transport for provider API requests.
///
/// Request/response bodies and headers are never logged. Non-2xx statuses are
/// returned to the provider adapter for classification; transport failures
/// surface as [AiProviderException] with kind [AiProviderErrorKind.network].
final class IoAiHttpTransport implements AiHttpTransport {
  const IoAiHttpTransport({
    this.timeout = const Duration(seconds: 20),
    this.maxResponseBytes = 4 * 1024 * 1024,
  });

  final Duration timeout;
  final int maxResponseBytes;

  @override
  Future<AiHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      headers.forEach(request.headers.set);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(timeout);
      final bytes = <int>[];
      await for (final chunk in response.timeout(timeout)) {
        if (bytes.length + chunk.length > maxResponseBytes) {
          throw const AiProviderException(AiProviderErrorKind.invalidResponse);
        }
        bytes.addAll(chunk);
      }
      final body = utf8.decode(bytes);
      return AiHttpResponse(
        statusCode: response.statusCode,
        body: body,
      );
    } on AiProviderException {
      rethrow;
    } on TimeoutException {
      throw const AiProviderException(AiProviderErrorKind.network);
    } on SocketException {
      throw const AiProviderException(AiProviderErrorKind.network);
    } on HandshakeException {
      throw const AiProviderException(AiProviderErrorKind.network);
    } on HttpException {
      throw const AiProviderException(AiProviderErrorKind.network);
    } on FormatException {
      throw const AiProviderException(AiProviderErrorKind.invalidResponse);
    } on OSError {
      throw const AiProviderException(AiProviderErrorKind.network);
    } finally {
      client.close(force: true);
    }
  }
}
