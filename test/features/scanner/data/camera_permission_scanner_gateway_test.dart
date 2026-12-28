import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/scanner/data/camera_permission_scanner_gateway.dart';
import 'package:universal_document_studio/features/scanner/domain/camera_permission_source.dart';
import 'package:universal_document_studio/features/scanner/domain/scanner_contracts.dart';

final class _FakePermissionSource implements CameraPermissionSource {
  _FakePermissionSource({
    this.checkState = CameraPermissionState.denied,
  });

  CameraPermissionState checkState;
  CameraPermissionState requestState = CameraPermissionState.granted;
  Object? checkError;
  Object? requestError;
  int checkCalls = 0;
  int requestCalls = 0;

  @override
  Future<CameraPermissionState> checkPermission() async {
    checkCalls++;
    final error = checkError;
    if (error != null) {
      throw error;
    }
    return checkState;
  }

  @override
  Future<CameraPermissionState> requestPermission() async {
    requestCalls++;
    final error = requestError;
    if (error != null) {
      throw error;
    }
    return requestState;
  }
}

void main() {
  group('CameraPermissionScannerGateway', () {
    test('maps every permission state for checkAccess', () async {
      final source = _FakePermissionSource();
      final gateway = CameraPermissionScannerGateway(permissionSource: source);

      final expectations = <CameraPermissionState, ScannerAccessStatus>{
        CameraPermissionState.granted: ScannerAccessStatus.granted,
        CameraPermissionState.denied: ScannerAccessStatus.denied,
        CameraPermissionState.permanentlyDenied:
            ScannerAccessStatus.permanentlyDenied,
        CameraPermissionState.restricted: ScannerAccessStatus.unavailable,
        CameraPermissionState.unavailable: ScannerAccessStatus.unavailable,
      };

      for (final entry in expectations.entries) {
        source.checkState = entry.key;
        final access = await gateway.checkAccess();
        expect(access.status, entry.value, reason: entry.key.name);
      }
      expect(source.checkCalls, expectations.length);
    });

    test('maps request results and reports honest messages', () async {
      final source = _FakePermissionSource();
      final gateway = CameraPermissionScannerGateway(permissionSource: source);

      source.requestState = CameraPermissionState.denied;
      final denied = await gateway.requestAccess();
      expect(denied.status, ScannerAccessStatus.denied);
      expect(denied.message, CameraPermissionScannerGateway.deniedMessage);

      source.requestState = CameraPermissionState.permanentlyDenied;
      final permanentlyDenied = await gateway.requestAccess();
      expect(permanentlyDenied.status, ScannerAccessStatus.permanentlyDenied);
      expect(
        permanentlyDenied.message,
        CameraPermissionScannerGateway.permanentlyDeniedMessage,
      );

      source.requestState = CameraPermissionState.granted;
      final granted = await gateway.requestAccess();
      expect(granted.status, ScannerAccessStatus.granted);
      expect(granted.message, CameraPermissionScannerGateway.grantedMessage);
      expect(granted.message, contains('not available in this build yet'));
    });

    test('reports unavailable and blocked access honestly', () async {
      final source = _FakePermissionSource(
        checkState: CameraPermissionState.restricted,
      );
      final gateway = CameraPermissionScannerGateway(permissionSource: source);

      final restricted = await gateway.checkAccess();
      expect(restricted.status, ScannerAccessStatus.unavailable);
      expect(
        restricted.message,
        CameraPermissionScannerGateway.restrictedMessage,
      );

      source.checkState = CameraPermissionState.unavailable;
      final unavailable = await gateway.checkAccess();
      expect(unavailable.status, ScannerAccessStatus.unavailable);
      expect(
        unavailable.message,
        CameraPermissionScannerGateway.unavailableMessage,
      );
    });

    test('maps permission source errors to an honest unavailable state',
        () async {
      final source = _FakePermissionSource()..checkError = StateError('plugin');
      final gateway = CameraPermissionScannerGateway(permissionSource: source);

      final check = await gateway.checkAccess();
      expect(check.status, ScannerAccessStatus.unavailable);
      expect(check.message, CameraPermissionScannerGateway.unavailableMessage);

      source
        ..checkError = null
        ..requestError = StateError('plugin');
      final request = await gateway.requestAccess();
      expect(request.status, ScannerAccessStatus.unavailable);
      expect(
        request.message,
        CameraPermissionScannerGateway.unavailableMessage,
      );
    });
  });
}
