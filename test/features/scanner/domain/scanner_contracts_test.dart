import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/scanner/domain/scanner_contracts.dart';

void main() {
  group('ScannerAccess', () {
    test('exposes the status for each named constructor', () {
      expect(
        const ScannerAccess.unavailable().status,
        ScannerAccessStatus.unavailable,
      );
      expect(
        const ScannerAccess.denied().status,
        ScannerAccessStatus.denied,
      );
      expect(
        const ScannerAccess.permanentlyDenied().status,
        ScannerAccessStatus.permanentlyDenied,
      );
      expect(
        const ScannerAccess.granted().status,
        ScannerAccessStatus.granted,
      );
    });

    test('keeps an optional message', () {
      const access = ScannerAccess.granted(message: 'Camera is ready.');
      expect(access.status, ScannerAccessStatus.granted);
      expect(access.message, 'Camera is ready.');
      expect(const ScannerAccess.denied().message, isNull);
    });
  });

  group('UnavailableScannerGateway', () {
    test('reports an honest unavailable state for check and request', () async {
      const gateway = UnavailableScannerGateway();

      final check = await gateway.checkAccess();
      final request = await gateway.requestAccess();

      expect(check.status, ScannerAccessStatus.unavailable);
      expect(check.message, UnavailableScannerGateway.unavailableMessage);
      expect(request.status, ScannerAccessStatus.unavailable);
      expect(request.message, UnavailableScannerGateway.unavailableMessage);
    });
  });

  test('ScanMode lists the document and QR modes', () {
    expect(ScanMode.values, <ScanMode>[ScanMode.document, ScanMode.qr]);
  });
}
