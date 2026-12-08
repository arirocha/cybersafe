import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/main.dart';
import 'package:app/telas/tela_login.dart';

void main() {
  testWidgets('A aplicação abre na tela de login sem sessão salva', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const CyberSafeApp());
    await tester.pump();
    await tester.pump();

    expect(find.byType(CyberSafeApp), findsOneWidget);
    expect(find.byType(TelaLogin), findsOneWidget);
  });
}
