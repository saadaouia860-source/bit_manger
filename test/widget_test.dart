import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:batimanager/main.dart';

void main() {
  testWidgets('BatiManager opens the authentication screen', (tester) async {
    final app = AppProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: app,
        child: const BatiManagerApp(),
      ),
    );
    expect(find.text('BatiManager'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
