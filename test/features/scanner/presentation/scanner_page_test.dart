import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/design_system/design_system.dart';
import 'package:universal_document_studio/features/scanner/application/scanner_controller.dart';
import 'package:universal_document_studio/features/scanner/domain/scanner_contracts.dart';
import 'package:universal_document_studio/features/scanner/presentation/scanner_page.dart';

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
    return requestResult;
  }
}

Future<void> _pumpPage(
  WidgetTester tester,
  ScannerController controller,
) async {
  tester.view.physicalSize = const Size(480, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: NexorTheme.light(),
      home: Scaffold(body: ScannerPage(controller: controller)),
    ),
  );
  await tester.pump();
}

ListTile _tile(WidgetTester tester, Key key) {
  return tester.widget<ListTile>(find.byKey(key));
}

void main() {
  testWidgets('shows both scan entries and the unavailable state by default', (
    tester,
  ) async {
    final controller = ScannerController(
      gateway: const UnavailableScannerGateway(),
    );
    await controller.checkAccess();

    await _pumpPage(tester, controller);

    expect(find.text('Document scan'), findsOneWidget);
    expect(find.text('QR code scan'), findsOneWidget);
    expect(find.byKey(ScannerPage.unavailableKey), findsOneWidget);
    expect(find.textContaining('no camera implementation'), findsOneWidget);
    expect(find.byKey(ScannerPage.requestAccessButtonKey), findsNothing);
  });

  testWidgets('selecting an entry marks it as the active mode', (tester) async {
    final controller = ScannerController(
      gateway: const UnavailableScannerGateway(),
    );
    await controller.checkAccess();
    await _pumpPage(tester, controller);

    expect(_tile(tester, ScannerPage.documentEntryKey).selected, isFalse);
    expect(_tile(tester, ScannerPage.qrEntryKey).selected, isFalse);

    await tester.tap(find.byKey(ScannerPage.documentEntryKey));
    await tester.pump();

    expect(_tile(tester, ScannerPage.documentEntryKey).selected, isTrue);
    expect(_tile(tester, ScannerPage.qrEntryKey).selected, isFalse);

    await tester.tap(find.byKey(ScannerPage.qrEntryKey));
    await tester.pump();

    expect(_tile(tester, ScannerPage.qrEntryKey).selected, isTrue);
    expect(_tile(tester, ScannerPage.documentEntryKey).selected, isFalse);
  });

  testWidgets('shows the checking state while the access check is pending', (
    tester,
  ) async {
    final pending = Completer<ScannerAccess>();
    final gateway = _FakeScannerGateway()..pendingCheck = pending;
    final controller = ScannerController(gateway: gateway);
    unawaited(controller.checkAccess());

    await _pumpPage(tester, controller);

    expect(find.byKey(ScannerPage.checkingKey), findsOneWidget);
    expect(find.text('Checking camera access…'), findsOneWidget);

    pending.complete(const ScannerAccess.granted());
    await tester.pump();
    await tester.pump();

    expect(find.byKey(ScannerPage.checkingKey), findsNothing);
    expect(find.byKey(ScannerPage.grantedKey), findsOneWidget);
    expect(find.text('Camera permission granted'), findsOneWidget);
  });

  testWidgets('denied access offers a permission request and updates', (
    tester,
  ) async {
    final gateway = _FakeScannerGateway(
      checkResult: const ScannerAccess.denied(),
      requestResult: const ScannerAccess.granted(),
    );
    final controller = ScannerController(gateway: gateway);
    await controller.checkAccess();

    await _pumpPage(tester, controller);

    expect(find.byKey(ScannerPage.deniedKey), findsOneWidget);
    expect(find.text('Camera permission is needed'), findsOneWidget);

    await tester.tap(find.byKey(ScannerPage.requestAccessButtonKey));
    await tester.pump();
    await tester.pump();

    expect(gateway.requestCalls, 1);
    expect(find.byKey(ScannerPage.deniedKey), findsNothing);
    expect(find.byKey(ScannerPage.grantedKey), findsOneWidget);
  });

  testWidgets('permanently denied access explains settings and rechecks', (
    tester,
  ) async {
    final gateway = _FakeScannerGateway(
      checkResult: const ScannerAccess.permanentlyDenied(),
    );
    final controller = ScannerController(gateway: gateway);
    await controller.checkAccess();
    await _pumpPage(tester, controller);

    expect(find.byKey(ScannerPage.permanentlyDeniedKey), findsOneWidget);
    expect(find.textContaining('Android Settings'), findsOneWidget);

    gateway.checkResult = const ScannerAccess.granted();
    await tester.tap(find.byKey(ScannerPage.checkAgainButtonKey));
    await tester.pump();
    await tester.pump();

    expect(gateway.checkCalls, 2);
    expect(find.byKey(ScannerPage.grantedKey), findsOneWidget);
  });

  testWidgets('access check error can be retried', (tester) async {
    final gateway = _FakeScannerGateway()..checkError = StateError('no bridge');
    final controller = ScannerController(gateway: gateway);
    await controller.checkAccess();
    await _pumpPage(tester, controller);

    expect(find.byKey(ScannerPage.errorKey), findsOneWidget);
    expect(find.text('Camera access could not be checked'), findsOneWidget);

    gateway
      ..checkError = null
      ..checkResult = const ScannerAccess.granted();
    await tester.tap(find.byKey(ScannerPage.checkAgainButtonKey));
    await tester.pump();
    await tester.pump();

    expect(gateway.checkCalls, 2);
    expect(find.byKey(ScannerPage.errorKey), findsNothing);
    expect(find.byKey(ScannerPage.grantedKey), findsOneWidget);
  });

  testWidgets('permission request failure keeps the denied state and shows why',
      (
    tester,
  ) async {
    final gateway = _FakeScannerGateway(
      checkResult: const ScannerAccess.denied(),
    )..requestError = StateError('blocked');
    final controller = ScannerController(gateway: gateway);
    await controller.checkAccess();
    await _pumpPage(tester, controller);

    await tester.tap(find.byKey(ScannerPage.requestAccessButtonKey));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(ScannerPage.deniedKey), findsOneWidget);
    expect(find.byKey(ScannerPage.errorTextKey), findsOneWidget);
    expect(
      find.text('Camera permission could not be requested.'),
      findsOneWidget,
    );
  });
}
