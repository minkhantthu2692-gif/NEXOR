/// Camera permission state reported by a platform permission source.
enum CameraPermissionState {
  /// Camera permission is granted.
  granted,

  /// Camera permission is denied and can be requested again.
  denied,

  /// Camera permission is permanently denied. The user must enable it in
  /// system settings.
  permanentlyDenied,

  /// Camera permission is blocked by a device restriction.
  restricted,

  /// Camera permission status could not be determined on this platform.
  unavailable,
}

/// Platform boundary for checking and requesting camera permission.
///
/// Implementations only report permission state. They must not open the
/// camera, capture images, or read QR codes.
abstract interface class CameraPermissionSource {
  /// Checks camera permission without prompting the user.
  Future<CameraPermissionState> checkPermission();

  /// Requests camera permission. It must not capture or save anything.
  Future<CameraPermissionState> requestPermission();
}
