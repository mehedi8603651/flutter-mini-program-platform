import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'rich typography, responsive spacing and decoration are deterministic',
    () {
      final n = Mp.theme(
        data: const MpThemeData(
          colors: {'accent': '#112233'},
          spacing: {'gap': 12},
          typography: {'caption': MpTextStyle(italic: true, color: '@accent')},
        ),
        child: Mp.row(
          mainAxisAlignment: MpMainAxisAlignment.spaceBetween,
          spacing: '@gap',
          children: [
            Mp.container(
              padding: const MpInsets.all(4),
              margin: const MpInsets.symmetric(horizontal: 8),
              decoration: const MpDecoration(
                borderRadius: MpBorderRadius.only(topLeft: 8),
                border: MpBorder(bottom: MpBorderSide(width: 1)),
              ),
              child: Mp.richText(
                spans: [
                  const MpTextSpan(
                    text: 'Hello',
                    style: MpTextStyle(weight: MpFontWeight.bold),
                  ),
                  MpWidgetSpan(child: Mp.text('বাংলা')),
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
      () => Mp.column(
        children: [],
        crossAxisAlignment: MpCrossAxisAlignment.baseline,
      ),
      throwsArgumentError,
    );
    expect(() => Mp.row(children: [], spacing: -1), throwsArgumentError);
    expect(
      () => Mp.constrainedBox(
        child: Mp.text('x'),
        constraints: const MpConstraints(minWidth: 5, maxWidth: 1),
      ),
      throwsArgumentError,
    );
    expect(
      () => Mp.text('x', style: const MpTextStyle(size: double.infinity)),
      throwsArgumentError,
    );
    expect(
      () => Mp.fractionallySizedBox(child: Mp.text('x'), widthFactor: -1),
      throwsArgumentError,
    );
  });
}
