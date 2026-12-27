import 'dart:math';

import '../../../core/errors/secret_storage_exceptions.dart';
import '../../../core/storage/secret_store.dart';
import '../domain/ai_api_key_metadata.dart';
import '../domain/ai_configuration.dart';
import '../domain/ai_configuration_exceptions.dart';
import '../domain/ai_configuration_repository.dart';
import '../domain/ai_model.dart';
import '../domain/ai_model_option.dart';
import '../domain/ai_provider.dart';
import '../domain/ai_provider_gateway.dart';
import '../domain/ai_task.dart';

typedef AiConfigurationListener = void Function();

/// Lifecycle of the initial AI configuration load.
enum AiConfigurationStatus { loading, ready, error }

typedef AiIdGenerator = String Function(String prefix);

/// Owns AI provider, key metadata, model discovery, and model-routing state.
///
/// This is pure Dart (no Flutter/widget imports). Secret key values are stored
/// only through [SecretStore]; configuration persistence contains no secrets.
final class AiConfigurationController {
  AiConfigurationController({
    required AiConfigurationRepository repository,
    required SecretStore secretStore,
    required AiProviderGateway providerGateway,
    DateTime Function()? clock,
    AiIdGenerator? idGenerator,
  })  : _repository = repository,
        _secretStore = secretStore,
        _providerGateway = providerGateway,
        _clock = clock ?? DateTime.now,
        _idGenerator = idGenerator;

  final AiConfigurationRepository _repository;
  final SecretStore _secretStore;
  final AiProviderGateway _providerGateway;
  final DateTime Function() _clock;
  final AiIdGenerator? _idGenerator;
  final List<AiConfigurationListener> _listeners = <AiConfigurationListener>[];
  final Random _random = Random.secure();

  AiConfiguration _configuration = AiConfiguration.empty();
  AiConfigurationStatus _status = AiConfigurationStatus.loading;
  AiConfigurationException? _loadError;
  AiConfigurationException? _operationError;
  bool _isSaving = false;
  bool _isDisposed = false;
  final Set<String> _testingKeyIds = <String>{};
  final Set<String> _refreshingProviderIds = <String>{};
  final List<AiModelOption> _discoveredModels = <AiModelOption>[];

  /// Prefix for the secure-store entry holding an API key's secret value.
  static String apiKeySecretKey(String keyId) => 'ai.apiKey.$keyId';

  AiConfiguration get configuration => _configuration;
  AiConfigurationStatus get status => _status;
  AiConfigurationException? get loadError => _loadError;
  AiConfigurationException? get operationError => _operationError;
  bool get isSaving => _isSaving;
  bool get isDisposed => _isDisposed;

  bool isTestingKey(String keyId) => _testingKeyIds.contains(keyId);

  bool isRefreshingProvider(String providerId) {
    return _refreshingProviderIds.contains(providerId);
  }

  List<AiModelOption> get discoveredModels {
    return List<AiModelOption>.unmodifiable(_discoveredModels);
  }

  /// Discovered models plus currently persisted model references for providers
  /// that still exist. Persisted references remain selectable after restart
  /// before discovery runs again.
  List<AiModelOption> get availableModels {
    final seen = <AiModelRef>{};
    final options = <AiModelOption>[];
    final persistedRefs = <AiModelRef>[
      if (_configuration.defaultModel != null) _configuration.defaultModel!,
      ..._configuration.taskOverrides.values,
    ];

    for (final provider in _configuration.providers) {
      for (final option in _discoveredModels) {
        if (option.providerId == provider.id && seen.add(option.ref)) {
          options.add(option);
        }
      }
      for (final ref in persistedRefs) {
        if (ref.providerId == provider.id && seen.add(ref)) {
          options.add(AiModelOption(ref: ref));
        }
      }
    }
    return List<AiModelOption>.unmodifiable(options);
  }

  /// User-facing description of a model reference without secrets.
  String describeModel(AiModelRef ref) {
    final provider = _configuration.providerById(ref.providerId);
    final providerLabel = provider?.label ?? ref.providerId;
    return '$providerLabel · ${ref.modelId}';
  }

  AiModelRef? effectiveModelFor(AiTask task) {
    return _configuration.effectiveModelFor(task);
  }

  /// Returns the first usable API key secret for [providerId], or `null`.
  ///
  /// This is intended only for provider-backed feature execution (for example
  /// translation). Callers must not log, display, or persist the returned
  /// value. Secret values are read only from the platform [SecretStore].
  Future<String?> readProviderApiKey(String providerId) async {
    if (_isDisposed) {
      return null;
    }
    for (final key in _configuration.keysForProvider(providerId)) {
      final secret = await _secretStore.read(apiKeySecretKey(key.id));
      if (secret != null && secret.trim().isNotEmpty) {
        return secret;
      }
    }
    return null;
  }

  void addListener(AiConfigurationListener listener) {
    if (_isDisposed) {
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(AiConfigurationListener listener) {
    _listeners.remove(listener);
  }

  void dispose() {
    _isDisposed = true;
    _listeners.clear();
  }

  Future<void> load() async {
    if (_isDisposed) {
      return;
    }
    _status = AiConfigurationStatus.loading;
    _loadError = null;
    _operationError = null;
    _notify();

    try {
      final loaded = await _repository.load();
      if (_isDisposed) {
        return;
      }
      _configuration = loaded;
      _discoveredModels.clear();
      _status = AiConfigurationStatus.ready;
    } on AiConfigurationException catch (error) {
      if (_isDisposed) {
        return;
      }
      _loadError = error;
      _status = AiConfigurationStatus.error;
    } on Object {
      if (_isDisposed) {
        return;
      }
      _loadError = const AiOperationException(
        'AI configuration could not be loaded from local storage.',
      );
      _status = AiConfigurationStatus.error;
    }
    _notify();
  }

  Future<AiProvider?> addProvider({
    required AiProviderType type,
    String? label,
    String? baseUrl,
  }) async {
    if (!_canMutate()) {
      return null;
    }
    _beginSave();
    try {
      final trimmedLabel = (label ?? '').trim();
      final provider = AiProvider(
        id: _generateId('aiprov'),
        type: type,
        label: trimmedLabel.isEmpty ? type.label : trimmedLabel,
        baseUrl: baseUrl,
      );
      final next = _configuration.copyWith(
        providers: <AiProvider>[..._configuration.providers, provider],
      );
      await _repository.save(next);
      if (_isDisposed) {
        return null;
      }
      _configuration = next;
      return provider;
    } on Object catch (error) {
      _recordOperationError(error);
      return null;
    } finally {
      _endSave();
    }
  }

  Future<bool> removeProvider(String providerId) async {
    if (!_canMutate()) {
      return false;
    }
    _beginSave();
    try {
      if (_configuration.providerById(providerId) == null) {
        throw const InvalidAiConfigurationException('Provider not found.');
      }
      final keysToRemove = _configuration.keysForProvider(providerId);
      for (final key in keysToRemove) {
        await _secretStore.delete(apiKeySecretKey(key.id));
      }
      final nextDefaultModel =
          _configuration.defaultModel?.providerId == providerId
              ? null
              : _configuration.defaultModel;
      final nextOverrides = Map<AiTask, AiModelRef>.of(
        _configuration.taskOverrides,
      )..removeWhere((_, ref) => ref.providerId == providerId);
      final next = _configuration.copyWith(
        providers: _configuration.providers
            .where((provider) => provider.id != providerId)
            .toList(),
        apiKeys: _configuration.apiKeys
            .where((key) => key.providerId != providerId)
            .toList(),
        defaultModel: nextDefaultModel,
        taskOverrides: nextOverrides,
      );
      await _repository.save(next);
      if (_isDisposed) {
        return false;
      }
      _configuration = next;
      _discoveredModels.removeWhere(
        (option) => option.providerId == providerId,
      );
      return true;
    } on Object catch (error) {
      _recordOperationError(error);
      return false;
    } finally {
      _endSave();
    }
  }

  Future<AiApiKeyMetadata?> addKey({
    required String providerId,
    required String secret,
    String? label,
  }) async {
    if (!_canMutate()) {
      return null;
    }
    _beginSave();
    String? writtenSecretKey;
    try {
      final provider = _configuration.providerById(providerId);
      if (provider == null) {
        throw const InvalidAiConfigurationException('Provider not found.');
      }
      final trimmedSecret = secret.trim();
      if (trimmedSecret.isEmpty) {
        throw const InvalidAiConfigurationException(
          'API key must not be blank.',
        );
      }
      if (trimmedSecret.length > 4096 ||
          trimmedSecret.contains('\r') ||
          trimmedSecret.contains('\n') ||
          trimmedSecret.contains('\u0000')) {
        throw const InvalidAiConfigurationException(
          'API key contains unsupported characters.',
        );
      }
      final existingKeys = _configuration.keysForProvider(providerId);
      final trimmedLabel = (label ?? '').trim();
      final metadata = AiApiKeyMetadata(
        id: _generateId('aikey'),
        providerId: providerId,
        label: trimmedLabel.isEmpty
            ? 'API key ${existingKeys.length + 1}'
            : trimmedLabel,
      );
      final secretKey = apiKeySecretKey(metadata.id);
      await _secretStore.write(secretKey, trimmedSecret);
      writtenSecretKey = secretKey;
      final next = _configuration.copyWith(
        apiKeys: <AiApiKeyMetadata>[..._configuration.apiKeys, metadata],
      );
      await _repository.save(next);
      if (_isDisposed) {
        await _tryDeleteSecret(secretKey);
        return null;
      }
      _configuration = next;
      return metadata;
    } on Object catch (error) {
      final pendingSecretKey = writtenSecretKey;
      if (pendingSecretKey != null) {
        await _tryDeleteSecret(pendingSecretKey);
      }
      _recordOperationError(error);
      return null;
    } finally {
      _endSave();
    }
  }

  Future<bool> removeKey(String keyId) async {
    if (!_canMutate()) {
      return false;
    }
    _beginSave();
    try {
      if (_configuration.apiKeyById(keyId) == null) {
        throw const InvalidAiConfigurationException('API key not found.');
      }
      await _secretStore.delete(apiKeySecretKey(keyId));
      final next = _configuration.copyWith(
        apiKeys:
            _configuration.apiKeys.where((key) => key.id != keyId).toList(),
      );
      await _repository.save(next);
      if (_isDisposed) {
        return false;
      }
      _configuration = next;
      return true;
    } on Object catch (error) {
      _recordOperationError(error);
      return false;
    } finally {
      _endSave();
    }
  }

  Future<bool> testKey(String keyId) async {
    if (_isDisposed ||
        _status != AiConfigurationStatus.ready ||
        _isSaving ||
        _testingKeyIds.contains(keyId)) {
      return false;
    }
    _isSaving = true;
    _testingKeyIds.add(keyId);
    _operationError = null;
    _notify();
    try {
      final key = _configuration.apiKeyById(keyId);
      if (key == null) {
        throw const InvalidAiConfigurationException('API key not found.');
      }
      final provider = _configuration.providerById(key.providerId);
      if (provider == null) {
        throw const InvalidAiConfigurationException('Provider not found.');
      }
      final secret = await _secretStore.read(apiKeySecretKey(keyId));
      if (secret == null || secret.trim().isEmpty) {
        await _saveUpdatedKeyHealth(
          keyId,
          AiKeyHealthStatus.failed,
        );
        _operationError = const AiOperationException(
          'The stored API key is missing. Remove it and add the key again.',
        );
        return false;
      }
      try {
        await _providerGateway.discoverModels(
          provider: provider,
          apiKey: secret,
        );
        await _saveUpdatedKeyHealth(keyId, AiKeyHealthStatus.healthy);
        return !_isDisposed;
      } on AiProviderException catch (error) {
        await _saveUpdatedKeyHealth(keyId, AiKeyHealthStatus.failed);
        _operationError = AiOperationException(_describeProviderError(error));
        return false;
      }
    } on Object catch (error) {
      _recordOperationError(error);
      return false;
    } finally {
      _testingKeyIds.remove(keyId);
      _isSaving = false;
      _notify();
    }
  }

  Future<bool> refreshModels(String providerId) async {
    if (_isDisposed ||
        _status != AiConfigurationStatus.ready ||
        _isSaving ||
        _refreshingProviderIds.contains(providerId)) {
      return false;
    }
    _isSaving = true;
    _refreshingProviderIds.add(providerId);
    _operationError = null;
    _notify();
    try {
      final provider = _configuration.providerById(providerId);
      if (provider == null) {
        throw const InvalidAiConfigurationException('Provider not found.');
      }
      final providerKeys = _configuration.keysForProvider(providerId);
      if (providerKeys.isEmpty) {
        _operationError = const AiOperationException(
          'Add an API key before loading models.',
        );
        return false;
      }

      final updatedKeys = List<AiApiKeyMetadata>.of(_configuration.apiKeys);
      AiProviderException? lastProviderError;
      var hadMissingSecret = false;
      List<AiModelOption>? discovered;
      var succeeded = false;

      for (final key in providerKeys) {
        final secret = await _secretStore.read(apiKeySecretKey(key.id));
        if (secret == null || secret.trim().isEmpty) {
          hadMissingSecret = true;
          _replaceKeyMetadata(
            updatedKeys,
            key.withHealth(
              AiKeyHealthStatus.failed,
              checkedAt: _nowUtc(),
            ),
          );
          continue;
        }
        try {
          final models = await _providerGateway.discoverModels(
            provider: provider,
            apiKey: secret,
          );
          _replaceKeyMetadata(
            updatedKeys,
            key.withHealth(
              AiKeyHealthStatus.healthy,
              checkedAt: _nowUtc(),
            ),
          );
          final seen = <String>{};
          discovered = <AiModelOption>[
            for (final model in models)
              if (seen.add(model.modelId))
                AiModelOption(
                  ref: AiModelRef(
                    providerId: providerId,
                    modelId: model.modelId,
                  ),
                  displayName: model.displayName,
                ),
          ];
          succeeded = true;
          break;
        } on AiProviderException catch (error) {
          lastProviderError = error;
          _replaceKeyMetadata(
            updatedKeys,
            key.withHealth(
              AiKeyHealthStatus.failed,
              checkedAt: _nowUtc(),
            ),
          );
        }
      }

      final next = _configuration.copyWith(apiKeys: updatedKeys);
      await _repository.save(next);
      if (_isDisposed) {
        return false;
      }
      _configuration = next;

      if (!succeeded) {
        _operationError = AiOperationException(
          hadMissingSecret && lastProviderError == null
              ? 'Stored API keys are missing. Remove them and add keys again.'
              : _describeProviderError(lastProviderError),
        );
        return false;
      }

      final refreshed = discovered ?? const <AiModelOption>[];
      _discoveredModels.removeWhere(
        (option) => option.providerId == providerId,
      );
      _discoveredModels.addAll(refreshed);
      return true;
    } on Object catch (error) {
      _recordOperationError(error);
      return false;
    } finally {
      _refreshingProviderIds.remove(providerId);
      _isSaving = false;
      _notify();
    }
  }

  Future<bool> setDefaultModel(AiModelRef? ref) {
    return _saveTransformed((configuration) {
      return configuration.copyWith(
        defaultModel: ref == null
            ? null
            : AiModelRef(
                providerId: ref.providerId,
                modelId: ref.modelId,
              ),
      );
    });
  }

  Future<bool> setTaskOverride(AiTask task, AiModelRef? ref) {
    return _saveTransformed((configuration) {
      final overrides = Map<AiTask, AiModelRef>.of(
        configuration.taskOverrides,
      );
      if (ref == null) {
        overrides.remove(task);
      } else {
        overrides[task] = AiModelRef(
          providerId: ref.providerId,
          modelId: ref.modelId,
        );
      }
      return configuration.copyWith(taskOverrides: overrides);
    });
  }

  /// Clears AI configuration and stored API key secrets, recovering from load
  /// errors or resetting user AI setup.
  Future<bool> resetToDefaults() async {
    if (_isDisposed || _isSaving) {
      return false;
    }
    _isSaving = true;
    _operationError = null;
    _notify();
    try {
      for (final key in _configuration.apiKeys) {
        await _secretStore.delete(apiKeySecretKey(key.id));
      }
      final empty = AiConfiguration.empty();
      await _repository.save(empty);
      if (_isDisposed) {
        return false;
      }
      _configuration = empty;
      _discoveredModels.clear();
      _loadError = null;
      _status = AiConfigurationStatus.ready;
      return true;
    } on Object catch (error) {
      _recordOperationError(error);
      return false;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  bool _canMutate() {
    return !_isDisposed && _status == AiConfigurationStatus.ready && !_isSaving;
  }

  void _beginSave() {
    _isSaving = true;
    _operationError = null;
    _notify();
  }

  void _endSave() {
    if (!_isDisposed) {
      _isSaving = false;
      _notify();
    }
  }

  Future<bool> _saveTransformed(
    AiConfiguration Function(AiConfiguration configuration) transform,
  ) async {
    if (!_canMutate()) {
      return false;
    }
    _beginSave();
    try {
      final next = transform(_configuration);
      await _repository.save(next);
      if (_isDisposed) {
        return false;
      }
      _configuration = next;
      return true;
    } on Object catch (error) {
      _recordOperationError(error);
      return false;
    } finally {
      _endSave();
    }
  }

  Future<void> _saveUpdatedKeyHealth(
    String keyId,
    AiKeyHealthStatus status,
  ) async {
    final updatedKeys = List<AiApiKeyMetadata>.of(_configuration.apiKeys);
    final index = updatedKeys.indexWhere((key) => key.id == keyId);
    if (index < 0) {
      return;
    }
    updatedKeys[index] = updatedKeys[index].withHealth(
      status,
      checkedAt: _nowUtc(),
    );
    final next = _configuration.copyWith(apiKeys: updatedKeys);
    await _repository.save(next);
    if (!_isDisposed) {
      _configuration = next;
    }
  }

  void _replaceKeyMetadata(
    List<AiApiKeyMetadata> keys,
    AiApiKeyMetadata updated,
  ) {
    final index = keys.indexWhere((key) => key.id == updated.id);
    if (index >= 0) {
      keys[index] = updated;
    }
  }

  Future<void> _tryDeleteSecret(String secretKey) async {
    try {
      await _secretStore.delete(secretKey);
    } on SecretStorageException {
      // Best-effort rollback; the configuration was not updated.
    }
  }

  void _recordOperationError(Object error) {
    if (_isDisposed) {
      return;
    }
    _operationError = switch (error) {
      AiConfigurationException() => error,
      SecretStorageException() => const AiOperationException(
          'Secure storage is unavailable. Please try again.',
        ),
      _ => const AiOperationException(
          'AI configuration could not be saved.',
        ),
    };
  }

  String _describeProviderError(AiProviderException? error) {
    return switch (error?.kind) {
      AiProviderErrorKind.unauthorized =>
        'The API key was rejected by the provider.',
      AiProviderErrorKind.network =>
        'Could not reach the provider. Check your connection and try again.',
      AiProviderErrorKind.notFound =>
        'This provider does not support model discovery at the configured '
            'endpoint.',
      AiProviderErrorKind.rateLimited =>
        'The provider is rate limiting requests. Try again later.',
      AiProviderErrorKind.server =>
        'The provider reported a server error. Try again later.',
      AiProviderErrorKind.invalidResponse =>
        'The provider returned an unexpected response.',
      null => 'The provider request failed.',
    };
  }

  DateTime _nowUtc() => _clock().toUtc();

  String _generateId(String prefix) {
    final generator = _idGenerator;
    if (generator != null) {
      return generator(prefix);
    }
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    final micros = _nowUtc().microsecondsSinceEpoch.toRadixString(36);
    return '$prefix-$micros-$hex';
  }

  void _notify() {
    if (_isDisposed) {
      return;
    }
    for (final listener in List<AiConfigurationListener>.of(_listeners)) {
      listener();
    }
  }
}
