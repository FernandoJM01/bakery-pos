import 'package:bakery_pos/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('A selected chip is dark with white text, an unselected one light '
      'with dark text', () {
    for (final till in [false, true]) {
      final chip = AppTheme.claro(till: till).chipTheme;
      final color = chip.labelStyle!.color! as WidgetStateColor;
      expect(chip.selectedColor, isNot(Colors.white));
      expect(color.resolve({WidgetState.selected}), Colors.white);
      expect(color.resolve({}), isNot(Colors.white));
    }
  });
}
