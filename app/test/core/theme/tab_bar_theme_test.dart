import 'package:bakery_pos/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _tabs(ThemeData theme, {required bool scrollable}) => MaterialApp(
  theme: theme,
  home: DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        bottom: TabBar(
          isScrollable: scrollable,
          tabs: const [
            Tab(text: 'A'),
            Tab(text: 'B'),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  // Producción, Horno and Inventario showed a red screen for the baker and
  // the manager: the theme forced TabAlignment.start on fixed tab bars.
  for (final (name, theme) in [
    ('back office', AppTheme.backoffice()),
    ('till', AppTheme.claro(till: true)),
  ]) {
    testWidgets('$name theme draws fixed and scrollable tab bars', (
      tester,
    ) async {
      await tester.pumpWidget(_tabs(theme, scrollable: false));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(_tabs(theme, scrollable: true));
      expect(tester.takeException(), isNull);
    });
  }
}
