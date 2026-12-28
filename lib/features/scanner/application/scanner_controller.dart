import '../domain/scanner_contracts.dart';

typedef ScannerListener = void Function();

/// Lifecycle of the camera access check.
enum ScannerStatus { checking, ready, error }

/// Pure-Dart scanner state: the selected scan mode and the current camera
/// access state reported by a [ScannerGateway].
///
/// The controller does not capture images or read QR codes. It reports an
/// honest unavailable, denied, permanently denied, or granted access state so
/// the page never promises capture that is not implemented.
final class ScannerController {
  ScannerController({required ScannerGateway gateway}) : _gateway = gateway;

  final ScannerGateway _gateway;
  final List<ScannerListener> _listeners = <ScannerListener>[];

  ScannerStatus _status = ScannerStatus.checking;
  ScannerAccess? _access;
  ScanMode? _selectedMode;
  bool _isCheckingAccess = false;
  bool _isRequestingAccess = false;
  String? _errorMessage;
  bool _isDisposed = false;

  ScannerStatus get status => _status;
  ScannerAccess? get access => _access;
  ScannerAccessStatus? get accessStatus => _access?.status;
  ScanMode? get selectedMode => _selectedMode;
  bool get isRequestingAccess => _isRequestingAccess;
  String? get errorMessage => _errorMessage;
  bool get isDisposed => _isDisposed;

  void addListener(ScannerListener listener) {
    if (_isDisposed) {
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(ScannerListener listener) {
    _listeners.remove(listener);
  }

  void dispose() {
    _isDisposed = true;
    _listeners.clear();
  }

  /// Checks camera availability and permission through the gateway.
  Future<void> checkAccess() async {
    if (_isDisposed || _isCheckingAccess || _isRequestingAccess) {
      return;
    }
    _isCheckingAccess = true;
    _status = ScannerStatus.checking;
    _errorMessage = null;
    _notify();

    try {
      final access = await _gateway.checkAccess();
      if (_isDisposed) {
        return;
      }
      _access = access;
      _status = ScannerStatus.ready;
    } on Object {
      if (_isDisposed) {
        return;
      }
      _access = null;
      _errorMessage = 'Camera access could not be checked.';
      _status = ScannerStatus.error;
    } finally {
      _isCheckingAccess = false;
      _notify();
    }
  }

  /// Selects the scan mode shown as active on the page.
  bool selectMode(ScanMode mode) {
    if (_isDisposed) {
      return false;
    }
    if (_selectedMode == mode) {
      return true;
    }
    _selectedMode = mode;
    _notify();
    return true;
  }

  /// Asks the gateway to request camera permission.
  Future<void> requestAccess() async {
    if (_isDisposed || _isRequestingAccess || _status != ScannerStatus.ready) {
      return;
    }
    _isRequestingAccess = true;
    _errorMessage = null;
    _notify();

    try {
      final access = await _gateway.requestAccess();
      if (_isDisposed) {
        return;
      }
      _access = access;
    } on Object {
      if (_isDisposed) {
        return;
      }
      _errorMessage = 'Camera permission could not be requested.';
    } finally {
      if (!_isDisposed) {
        _isRequestingAccess = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (_isDisposed) {
      return;
    }
    for (final listener in List<ScannerListener>.of(_listeners)) {
      listener();
    }
  }
}
