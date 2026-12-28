import '../domain/camera_permission_source.dart';
import '../domain/scanner_contracts.dart';

/// Camera-access gateway backed by a [CameraPermissionSource].
///
/// Reports the real camera permission state. It does not open the camera,
/// capture images, or decode QR codes. A granted permission is reported
/// honestly while capture remains unavailable in this build.
final class CameraPermissionScannerGateway implements ScannerGateway {
  const CameraPermissionScannerGateway({
    required CameraPermissionSource permissionSource,
  }) : _permissionSource = permissionSource;

  final CameraPermissionSource _permissionSource;

  static const String grantedMessage =
      'Camera permission is granted. Camera capture and QR code scanning are '
      'not available in this build yet.';
  static const String deniedMessage =
      'Allow camera access to scan documents and QR codes.';
  static const String permanentlyDeniedMessage =
      'Turn on camera permission for NEXOR in Android Settings, then check '
      'again.';
  static const String restrictedMessage =
      'Camera access is restricted on this device.';
  static const String unavailableMessage =
      'Camera access is not available on this device.';

  @override
  Future<ScannerAccess> checkAccess() async {
    try {
      final state = await _permissionSource.checkPermission();
      return _toAccess(state);
    } on Object {
      return const ScannerAccess.unavailable(message: unavailableMessage);
    }
  }

  @override
  Future<ScannerAccess> requestAccess() async {
    try {
      final state = await _permissionSource.requestPermission();
      return _toAccess(state);
    } on Object {
      return const ScannerAccess.unavailable(message: unavailableMessage);
    }
  }

  ScannerAccess _toAccess(CameraPermissionState state) {
    return switch (state) {
      CameraPermissionState.granted =>
        const ScannerAccess.granted(message: grantedMessage),
      CameraPermissionState.denied =>
        const ScannerAccess.denied(message: deniedMessage),
      CameraPermissionState.permanentlyDenied =>
        const ScannerAccess.permanentlyDenied(
          message: permanentlyDeniedMessage,
        ),
      CameraPermissionState.restricted =>
        const ScannerAccess.unavailable(message: restrictedMessage),
      CameraPermissionState.unavailable =>
        const ScannerAccess.unavailable(message: unavailableMessage),
    };
  }
}
