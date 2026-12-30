import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:test/test.dart';

void main() {
  test('typography validates nested, inherited and bounded styles', () {
    MpDesignValidation.textStyle({
      'weight': 'w900',
      'medium': {'letterSpacing': 1},
      'backgroundColor': '#112233',
    }, 'style');
    for (final value in [
      {
        'fontVariations': {'wdth': double.nan},
      },
      {'fontFamilyFallback': List.filled(10, 'font')},
      {'decorationThickness': -1},
      {
        'medium': {
          'expanded': {'size': 1},
        },
      },
      {
        'fontFeatures': {'zero': -1},
      },
      {
        'gradient': {
          'colors': ['#112233'],
        },
      },
    ]) {
      expect(
        () => MpDesignValidation.textStyle(value, 'style'),
        throwsFormatException,
      );
    }
    expect(
      () => MpDesignValidation.theme({
        'typography': {
          'a': {'inherit': 'b'},
          'b': {'inherit': 'a'},
        },
      }),
      throwsFormatException,
    );
  });
}
