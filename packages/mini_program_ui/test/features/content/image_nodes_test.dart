import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('serializes responsive image sizing and validates bounds', () {
    const url = 'https://example.org/food.png';
    final props =
        Mp.image(
              src: url,
              medium: const MpImageSize(width: 320),
              expanded: const MpImageSize(height: 240),
              aspectRatio: 1.5,
              thumbnailSrc: url,
            ).toJson()['props']
            as Map;
    expect(props['medium'], {'width': 320});
    expect(props['expanded'], {'height': 240});
    expect(props['thumbnailSrc'], url);
    expect(props['aspectRatio'], 1.5);
    expect(() => Mp.image(src: url, aspectRatio: 0), throwsArgumentError);
    expect(
      () => Mp.image(src: url, medium: const MpImageSize()),
      throwsArgumentError,
    );
    expect(
      () => Mp.image(src: url, thumbnailSrc: 'http://bad.org'),
      throwsArgumentError,
    );
    expect(() => Mp.image(src: url, borderRadius: 513), throwsArgumentError);
  });

  test('images reject sensitive headers and unsafe sources', () {
    for (final name in ['Authorization', 'cookie', 'Host', 'X-Api-Key']) {
      expect(
        () => Mp.image(src: 'https://example.org/a', headers: {name: 'value'}),
        throwsArgumentError,
      );
    }
    for (final src in [
      'http://127.evil.org/image',
      'file:///x.png',
      '../secret.png',
      'https://u:p@example.org/x',
    ]) {
      expect(() => Mp.image(src: src), throwsArgumentError);
    }
  });

  test('image styling serializes only non-default presentation values', () {
    final node = Mp.image(
      src: 'https://example.com/food.png',
      alignment: MpImageAlignment.bottomRight,
      borderRadius: 16,
      opacity: 0.75,
    );

    expect(node.toJson()['props'], containsPair('alignment', 'bottomRight'));
    expect(node.toJson()['props'], containsPair('borderRadius', 16));
    expect(node.toJson()['props'], containsPair('opacity', 0.75));
    expect(
      Mp.image(src: 'https://example.com/a.png').toJson()['props'],
      isNot(contains('alignment')),
    );
  });

  test('image opacity is bounded', () {
    expect(
      () => Mp.image(src: 'https://example.com/a.png', opacity: 1.1),
      throwsArgumentError,
    );
  });
}
