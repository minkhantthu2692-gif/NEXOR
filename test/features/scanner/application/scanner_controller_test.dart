import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/features/scanner/application/scanner_controller.dart';
import 'package:universal_document_studio/features/scanner/domain/scanner_contracts.dart';

final class _FakeScannerGateway implements ScannerGateway {
  _FakeScannerGateway({
    this.checkResult = const ScannerAccess.unavailable(),
    this.requestResult = const ScannerAccess.granted(),
  });

  ScannerAccess checkResult;
  ScannerAccess requestResult;
  Object? checkError;
  Object? requestError;
  Completer<ScannerAccess>? pendingCheck;
  Completer<ScannerAccess>? pendingRequest;
  int checkCalls = 0;
  int requestCalls = 0;

  @override
  Future<ScannerAccess> checkAccess() async {
    checkCalls++;
    final error = checkError;
    if (error != null) {
      throw error;
    }
    final pending = pendingCheck;
    if (pending != null) {
      return pending.future;
    }
    return checkResult;
  }

  @override
  Future<ScannerAccess> requestAccess() async {
    requestCalls++;
    final error = requestError;
    if (error != null) {
      throw error;
    }
    final pending = pendingRequest;
    if (pending != null) {
      return pending.future;
    }
    return requestResult;
  }
}

void main() {
  test('starts in the checking state before the first check', () {
    final controller = ScannerController(gateway: _FakeScannerGateway());

    expect(controller.status, ScannerStatus.checking);
    expect(controller.accessStatus, isNull);
    expect(controller.selectedMode, isNull);
    expect(controller.errorMessage, isNull);
    expect(controller.isRequestingAccess, isFalse);
  });

  test('checkAccess stores the gateway result and notifies listeners',
      () async {
    final gateway = _FakeScannerGateway(
      checkResult: const ScannerAccess.unavailable(message: 'No camera.'),
    );
    final controller = ScannerController(gateway: gateway);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.checkAccess();

    expect(gateway.checkCalls, 1);
    expect(controller.status, ScannerStatus.ready);
    expect(controller.accessStatus, ScannerAccessStatus.unavailable);
    expect(controller.access?.message, 'No camera.');
    expect(notifications, greaterThanOrEqualTo(2));
  });

  test('checkAccess reports an error and can be retried', () async {
    final gateway = _FakeScannerGateway()..checkError = StateError('offline');
    final controller = ScannerController(gateway: gateway);

    await controller.checkAccess();

    expect(controller.status, ScannerStatus.error);
    expect(controller.accessStatus, isNull);
    expect(controller.errorMessage, 'Camera access could not be checked.');

    gateway
      ..checkError = null
      ..checkResult = const ScannerAccess.granted();

    await controller.checkAccess();

    expect(gateway.checkCalls, 2);
    expect(controller.status, ScannerStatus.ready);
    expect(controller.accessStatus, ScannerAccessStatus.granted);
    expect(controller.errorMessage, isNull);
  });

  test('selectMode updates the selected mode and notifies once', () {
    final controller = ScannerController(gateway: _FakeScannerGateway());
    var notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.selectMode(ScanMode.document), isTrue);
    expect(controller.selectedMode, ScanMode.document);
    expect(notifications, 1);

    expect(controller.selectMode(ScanMode.document), isTrue);
    expect(notifications, 1);

    expect(controller.selectMode(ScanMode.qr), isTrue);
    expect(controller.selectedMode, ScanMode.qr);
    expect(notifications, 2);
  });

  test('requestAccess asks the gateway and updates the access state', () async {
    final gateway = _FakeScannerGateway(
      checkResult: const ScannerAccess.denied(),
      requestResult: const ScannerAccess.granted(),
    );
    final controller = ScannerController(gateway: gateway);
    await controller.checkAccess();

    await controller.requestAccess();

    expect(gateway.requestCalls, 1);
    expect(controller.accessStatus, ScannerAccessStatus.granted);
    expect(controller.isRequestingAccess, isFalse);
    expect(controller.errorMessage, isNull);
  });

  test('requestAccess reports an error and keeps the previous access',
      () async {
    final gateway = _FakeScannerGateway(
      checkResult: const ScannerAccess.denied(),
    )..requestError = StateError('denied');
    final controller = ScannerController(gateway: gateway);
    await controller.checkAccess();

    await controller.requestAccess();

    expect(gateway.requestCalls, 1);
    expect(controller.status, ScannerStatus.ready);
    expect(controller.accessStatus, ScannerAccessStatus.denied);
    expect(
      controller.errorMessage,
      'Camera permission could not be requested.',
    );
    expect(controller.isRequestingAccess, isFalse);
  });

  test('requestAccess is ignored before the access check is ready', () async {
    final gateway = _FakeScannerGateway();
    final controller = ScannerController(gateway: gateway);

    await controller.requestAccess();

    expect(gateway.requestCalls, 0);
    expect(controller.status, ScannerStatus.checking);
  });

  test('ignores concurrent checks and work after dispose', () async {
    final pending = Completer<ScannerAccess>();
    final gateway = _FakeScannerGateway()..pendingCheck = pending;
    final controller = ScannerController(gateway: gateway);

    final first = controller.checkAccess();
    await controller.checkAccess();
    expect(gateway.checkCalls, 1);

    pending.complete(const ScannerAccess.granted());
    await first;
    expect(controller.accessStatus, ScannerAccessStatus.granted);

    controller.dispose();
    expect(controller.isDisposed, isTrue);
    expect(controller.selectMode(ScanMode.qr), isFalse);
    await controller.checkAccess();
    expect(gateway.checkCalls, 1);
  });
}
