import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/core/errors/secret_storage_exceptions.dart';
import 'package:universal_document_studio/platform/storage/android_keystore_secret_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(AndroidKeystoreSecretStore.channelName);
  late AndroidKeystoreSecretStore store;
  late List<MethodCall> calls;

  void mockChannel(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  setUp(() {
    calls = <MethodCall>[];
    store = AndroidKeystoreSecretStore();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('read forwards the key and returns the stored secret', () async {
    mockChannel((call) async {
      if (call.method == 'read') {
        return 'secret';
      }
      return null;
    });

    expect(await store.read('ai.key'), 'secret');
    expect(calls, hasLength(1));
    expect(calls.single.method, 'read');
    expect(calls.single.arguments, <String, Object>{'key': 'ai.key'});
  });

  test('read returns null when no secret is stored', () async {
    mockChannel((call) async => null);

    expect(await store.read('missing'), isNull);
  });

  test('write and delete forward their payloads', () async {
    mockChannel((call) async => null);

    await store.write('ai.key', 'secret');
    await store.delete('ai.key');

    expect(calls, hasLength(2));
    expect(calls[0].method, 'write');
    expect(calls[0].arguments, <String, Object>{
      'key': 'ai.key',
      'value': 'secret',
    });
    expect(calls[1].method, 'delete');
    expect(calls[1].arguments, <String, Object>{'key': 'ai.key'});
  });

  test('validates keys and values before calling the platform', () async {
    mockChannel((call) async => null);

    for (final key in <String>['', 'x' * 257, 'bad\u0000key']) {
      await expectLater(
        store.read(key),
        throwsA(
          isA<SecretStorageOperationException>()
              .having((error) => error.operation, 'operation', 'validation'),
        ),
      );
      await expectLater(
        store.write(key, 'secret'),
        throwsA(isA<SecretStorageOperationException>()),
      );
      await expectLater(
        store.delete(key),
        throwsA(isA<SecretStorageOperationException>()),
      );
    }
    await expectLater(
      store.write('key', ''),
      throwsA(
        isA<SecretStorageOperationException>()
            .having((error) => error.operation, 'operation', 'write')
            .having((error) => error.cause, 'cause', 'empty'),
      ),
    );
    expect(calls, isEmpty);
  });

  test('maps platform failures to typed secret storage errors', () async {
    mockChannel((call) async {
      throw PlatformException(code: 'keystore_error');
    });

    await expectLater(
      store.read('key'),
      throwsA(
        isA<SecretStorageOperationException>()
            .having((error) => error.operation, 'operation', 'read')
            .having((error) => error.cause, 'cause', 'keystore_error'),
      ),
    );
    await expectLater(
      store.write('key', 'value'),
      throwsA(
        isA<SecretStorageOperationException>()
            .having((error) => error.operation, 'operation', 'write'),
      ),
    );
    await expectLater(
      store.delete('key'),
      throwsA(
        isA<SecretStorageOperationException>()
            .having((error) => error.operation, 'operation', 'delete'),
      ),
    );
  });

  test('maps a missing platform implementation to a typed error', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async {
      throw MissingPluginException('no implementation');
    });

    await expectLater(
      store.read('key'),
      throwsA(
        isA<SecretStorageOperationException>().having(
          (error) => error.operation,
          'operation',
          'read',
        ),
      ),
    );
  });
}
