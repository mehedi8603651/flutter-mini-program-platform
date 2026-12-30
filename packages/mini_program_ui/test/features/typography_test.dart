import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('typography preserves minimal output and serializes overrides', () {
    expect(Mp.text('title').props, {'data': 'title'});
    final node = Mp.text(
      'title',
      medium: const MpTextStyle(size: 20),
      autoSize: true,
      minFontSize: 10,
      maxLines: 1,
      semanticLabel: 'Heading',
      style: const MpTextStyle(
        weight: MpFontWeight.w800,
        fontFamilyFallback: ['body'],
        fontFeatures: {'tnum': 1},
        fontVariations: {'wght': 500},
        decorationStyle: MpDecorationStyle.wavy,
      ),
    );
    final props = node.toJson()['props'] as Map;
    expect(props['medium'], {'size': 20});
    expect(props['style']['weight'], 'w800');
    expect(props['autoSize'], true);
    expect(props['semanticLabel'], 'Heading');
    expect(node.toJson(), node.toJson());
  });
  test('rejects invalid layout, style and aggregate rich text', () {
    for (final build in [
      () => Mp.text(
        'x',
        style: const MpTextStyle(fontFamilyFallback: ['https://bad']),
      ),
      () => Mp.text('x', style: const MpTextStyle(fontFeatures: {'bad': 1})),
      () => Mp.text('x', style: const MpTextStyle(strokeWidth: 90)),
      () => Mp.text('x', minFontSize: 0, autoSize: true),
      () => Mp.text('x', expandable: true),
      () => Mp.text('x' * 65537),
      () => Mp.richText(
        spans: [
          MpTextSpan(
            text: 'x',
            children: List.filled(256, const MpTextSpan(text: 'a')),
          ),
        ],
      ),
    ]) {
      expect(() => build().toJson(), throwsArgumentError);
    }
  });
}
