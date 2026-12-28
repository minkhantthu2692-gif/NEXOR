/// The scan modes offered on the Scanner tab.
enum ScanMode { document, qr }

/// Camera access state for the Scanner feature.
enum ScannerAccessStatus {
  /// Camera capture is not available in this build or on this device.
  unavailable,

  /// Camera permission was denied and can be requested again.
  denied,

  /// Camera permission is permanently denied. Enable it in system settings.
  permanentlyDenied,

  /// Camera permission is granted.
  granted,
}

/// Result of checking or requesting camera access.
///
/// [message] is an optional, non-secret explanation supplied by the gateway
/// that implements the check.
final class ScannerAccess {
  const ScannerAccess(this.status, {this.message});

  const ScannerAccess.unavailable({this.message})
      : status = ScannerAccessStatus.unavailable;

  const ScannerAccess.denied({this.message})
      : status = ScannerAccessStatus.denied;

  const ScannerAccess.permanentlyDenied({this.message})
      : status = ScannerAccessStatus.permanentlyDenied;

  const ScannerAccess.granted({this.message})
      : status = ScannerAccessStatus.granted;

  final ScannerAccessStatus status;
  final String? message;
}

/// Platform boundary for camera access in the Scanner feature.
///
/// No camera plugin, camera permission, or capture implementation is admitted
/// yet, so the runtime app uses [UnavailableScannerGateway]. A later authorized
/// task can add a platform-backed implementation without changing the
/// [ScannerController] or the page.
abstract interface class ScannerGateway {
  /// Checks camera availability and permission without prompting the user.
  Future<ScannerAccess> checkAccess();

  /// Requests camera permission. It must not capture or save anything.
  Future<ScannerAccess> requestAccess();
}

/// Honest default gateway used until a camera implementation exists.
final class UnavailableScannerGateway implements ScannerGateway {
  const UnavailableScannerGateway();

  static const String unavailableMessage =
      'Camera capture is not available in this build. NEXOR has no camera '
      'implementation and asks for no camera permission yet.';

  @override
  Future<ScannerAccess> checkAccess() async {
    return const ScannerAccess.unavailable(message: unavailableMessage);
  }

  @override
  Future<ScannerAccess> requestAccess() => checkAccess();
}
