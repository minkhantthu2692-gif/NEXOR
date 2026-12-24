import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';
import 'package:universal_document_studio/app/shell/app_shell.dart';

void main() {
  Future<void> pumpShell(WidgetTester tester) async {
    await tester.pumpWidget(const NexorApp());
  }

  testWidgets('app shell starts on the home destination', (tester) async {
    await tester.pumpWidget(const NexorApp());

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(find.byType(AppShell), findsOneWidget);
    expect(navigationBar.selectedIndex, AppDestination.home.index);
    expect(navigationBar.destinations, hasLength(AppDestination.values.length));
    expect(find.text('NEXOR'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.text('Your document workspace'), findsOneWidget);
  });

  testWidgets('selecting destinations updates the shell content', (
    tester,
  ) async {
    await pumpShell(tester);

    await tester.tap(find.text('Projects'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      AppDestination.projects.index,
    );
    expect(
      find.textContaining('Projects will appear here'),
      findsOneWidget,
    );
    expect(find.byTooltip('Search'), findsNothing);

    await tester.tap(find.text('Scanner'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.textContaining('Document and QR scanning will be added'),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.textContaining('Theme, storage, and AI settings will be added'),
      findsOneWidget,
    );

    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Your document workspace'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
  });
}
