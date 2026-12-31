import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:pocket_store/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const feed = '{"apps":[{"id":"demo","version":"1.0.0","title":"Demo"}]}';
  testWidgets('saved apps survive refresh and a failed catalog fetch', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'catalog': feed});
    final prefs = await SharedPreferences.getInstance();
    var attempts = 0;
    await tester.pumpWidget(
      PocketStore(
        prefs,
        MiniProgramCacheBundle.inMemory(),
        load: () async {
          if (attempts++ == 0) throw const FormatException();
          return feed.replaceFirst('1.0.0', '1.0.1');
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Using the saved catalog'), findsOneWidget);
    await tester.tap(find.byTooltip('Save Demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Demo'), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh catalog'));
    await tester.pumpAndSettle();
    expect(prefs.getString('catalog'), contains('1.0.1'));
    expect(prefs.getStringList('favorites'), ['demo']);
    await tester.enterText(find.byType(TextField), 'unmatched');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
  });
}
