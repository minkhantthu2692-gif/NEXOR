import 'package:flutter/services.dart';

import '../../core/errors/secret_storage_exceptions.dart';
import '../../core/storage/secret_store.dart';

/// [SecretStore] backed by an Android Keystore AES-GCM key.
///
/// The platform bridge encrypts each value before persisting ciphertext in
/// app-private preferences; plaintext never leaves the Dart/Kotlin boundary
/// beyond the method channel call and is never logged.
final class AndroidKeystoreSecretStore implements SecretStore {
  AndroidKeystoreSecretStore({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  /// Method channel shared with `SecureStorageBridge.kt`.
  static const String channelName =
      'com.nexor.universal_document_studio/secure_storage';

  final MethodChannel _channel;

  @override
  Future<String?> read(String key) async {
    _validateKey(key);
    try {
      return await _channel.invokeMethod<String>(
        'read',
        <String, Object>{'key': key},
      );
    } on PlatformException catch (error) {
      throw SecretStorageOperationException('read', cause: error.code);
    } on MissingPluginException catch (error) {
      throw SecretStorageOperationException('read', cause: error);
    }
  }

  @override
  Future<void> write(String key, String value) async {
    _validateKey(key);
    if (value.isEmpty) {
      throw const SecretStorageOperationException('write', cause: 'empty');
    }
    try {
      await _channel.invokeMethod<void>(
        'write',
        <String, Object>{'key': key, 'value': value},
      );
    } on PlatformException catch (error) {
      throw SecretStorageOperationException('write', cause: error.code);
    } on MissingPluginException catch (error) {
      throw SecretStorageOperationException('write', cause: error);
    }
  }

  @override
  Future<void> delete(String key) async {
    _validateKey(key);
    try {
      await _channel.invokeMethod<void>(
        'delete',
        <String, Object>{'key': key},
      );
    } on PlatformException catch (error) {
      throw SecretStorageOperationException('delete', cause: error.code);
    } on MissingPluginException catch (error) {
      throw SecretStorageOperationException('delete', cause: error);
    }
  }

  void _validateKey(String key) {
    if (key.isEmpty || key.length > 256 || key.contains('\u0000')) {
      throw const SecretStorageOperationException(
        'validation',
        cause: 'invalid key',
      );
    }
  }
}
