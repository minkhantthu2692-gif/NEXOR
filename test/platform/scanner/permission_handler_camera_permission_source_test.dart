import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:universal_document_studio/features/scanner/domain/camera_permission_source.dart';
import 'package:universal_document_studio/platform/scanner/permission_handler_camera_permission_source.dart';

void main() {
  group('mapCameraPermissionStatus', () {
    test('maps each plugin permission status to a camera permission state', () {
      expect(
        mapCameraPermissionStatus(PermissionStatus.granted),
        CameraPermissionState.granted,
      );
      expect(
        mapCameraPermissionStatus(PermissionStatus.limited),
        CameraPermissionState.granted,
      );
      expect(
        mapCameraPermissionStatus(PermissionStatus.denied),
        CameraPermissionState.denied,
      );
      expect(
        mapCameraPermissionStatus(PermissionStatus.permanentlyDenied),
        CameraPermissionState.permanentlyDenied,
      );
      expect(
        mapCameraPermissionStatus(PermissionStatus.restricted),
        CameraPermissionState.restricted,
      );
      expect(
        mapCameraPermissionStatus(PermissionStatus.provisional),
        CameraPermissionState.unavailable,
      );
    });
  });

  group('PermissionHandlerCameraPermissionSource', () {
    test('uses the injected status readers for check and request', () async {
      var requested = 0;
      final source = PermissionHandlerCameraPermissionSource(
        checkStatus: () async => PermissionStatus.denied,
        requestStatus: () async {
          requested++;
          return PermissionStatus.permanentlyDenied;
        },
      );

      expect(await source.checkPermission(), CameraPermissionState.denied);
      expect(
        await source.requestPermission(),
        CameraPermissionState.permanentlyDenied,
      );
      expect(requested, 1);
    });
  });
}
