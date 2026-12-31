import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'rich typography, responsive spacing and decoration are deterministic',
    () {
      final n = MpTheme(
        data: const MpThemeData(
          colors: {'accent': '#112233'},
          spacing: {'gap': 12},
          typography: {'caption': MpTextStyle(italic: true, color: '@accent')},
        ),
        child: MpRow(
          mainAxisAlignment: MpMainAxisAlignment.spaceBetween,
          spacing: '@gap',
          children: [
            MpContainer(
              padding: const MpInsets.all(4),
              margin: const MpInsets.symmetric(horizontal: 8),
              decoration: const MpDecoration(
                borderRadius: MpBorderRadius.only(topLeft: 8),
                border: MpBorder(bottom: MpBorderSide(width: 1)),
              ),
              child: MpRichText(
                spans: [
                  const MpTextSpan(
                    text: 'Hello',
                    style: MpTextStyle(weight: MpFontWeight.bold),
                  ),
                  MpWidgetSpan(child: MpText('বাংলা')),
                ],
              ),
            ),
          ],
        ),
      );
      expect(n.children.single.props['mainAxisAlignment'], 'spaceBetween');
      expect(n.children.single.props['spacing'], '@gap');
      expect(n.toJson(), n.toJson());
    },
  );
  test('invalid geometry and typography are rejected', () {
    expect(
      () => MpColumn(
        children: [],
        crossAxisAlignment: MpCrossAxisAlignment.baseline,
      ),
      throwsArgumentError,
    );
    expect(() => MpRow(children: [], spacing: -1), throwsArgumentError);
    expect(
      () => MpConstrainedBox(
        child: MpText('x'),
        constraints: const MpConstraints(minWidth: 5, maxWidth: 1),
      ),
      throwsArgumentError,
    );
    expect(
      () => MpText('x', style: const MpTextStyle(size: double.infinity)),
      throwsArgumentError,
    );
    expect(
      () => MpFractionallySizedBox(child: MpText('x'), widthFactor: -1),
      throwsArgumentError,
    );
  });
}
