import 'package:permission_handler/permission_handler.dart';

import '../../features/scanner/domain/camera_permission_source.dart';

/// Reports camera permission through the admitted `permission_handler` plugin.
///
/// On Android, `checkPermission` never reports `permanentlyDenied`; only a
/// request result can. A denied request can therefore become permanently
/// denied after the user denies the system dialog.
final class PermissionHandlerCameraPermissionSource
    implements CameraPermissionSource {
  const PermissionHandlerCameraPermissionSource({
    Future<PermissionStatus> Function()? checkStatus,
    Future<PermissionStatus> Function()? requestStatus,
  })  : _checkStatus = checkStatus,
        _requestStatus = requestStatus;

  final Future<PermissionStatus> Function()? _checkStatus;
  final Future<PermissionStatus> Function()? _requestStatus;

  @override
  Future<CameraPermissionState> checkPermission() async {
    final status = await (_checkStatus?.call() ?? Permission.camera.status);
    return mapCameraPermissionStatus(status);
  }

  @override
  Future<CameraPermissionState> requestPermission() async {
    final status =
        await (_requestStatus?.call() ?? Permission.camera.request());
    return mapCameraPermissionStatus(status);
  }
}

/// Maps a `permission_handler` [PermissionStatus] to a scanner permission state.
CameraPermissionState mapCameraPermissionStatus(PermissionStatus status) {
  if (status.isGranted || status.isLimited) {
    return CameraPermissionState.granted;
  }
  if (status.isPermanentlyDenied) {
    return CameraPermissionState.permanentlyDenied;
  }
  if (status.isRestricted) {
    return CameraPermissionState.restricted;
  }
  if (status.isDenied) {
    return CameraPermissionState.denied;
  }
  return CameraPermissionState.unavailable;
}
