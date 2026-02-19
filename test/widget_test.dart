import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beam/src/app.dart';

void main() {
  testWidgets('Beam app builds', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: BeamApp()));
    expect(find.text('Today'), findsWidgets);
  });
}
