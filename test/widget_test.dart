import 'package:flutter_test/flutter_test.dart';
import 'package:universal_document_studio/app/app.dart';

void main() {
  testWidgets('foundation home page renders', (tester) async {
    await tester.pumpWidget(const NexorApp());

    expect(find.text('NEXOR'), findsOneWidget);
    expect(find.text('Your document workspace'), findsOneWidget);
    expect(find.text('Import documents'), findsOneWidget);
  });
}
