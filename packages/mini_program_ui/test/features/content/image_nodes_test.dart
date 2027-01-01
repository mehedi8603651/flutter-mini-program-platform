import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'asset shortcut keeps styling and marks only safe source images for build',
    () {
      final props =
          MpResponsiveImage.asset(
                'images/hero.png',
                preferred: MpImageVariant.small,
                width: 120,
                semanticLabel: 'Hero',
              ).toJson()['props']
              as Map;
      expect(props['resizeAsset'], 'images/hero.png');
      expect(props['preferredVariant'], 'small');
      expect(props['width'], 120);
      expect(props['semanticLabel'], 'Hero');
      for (final path in [
        '../a.png',
        '{{state.image}}',
        'https://example.com/a.png',
      ]) {
        expect(
          () => MpResponsiveImage.asset(path, preferred: MpImageVariant.thumb),
          throwsArgumentError,
        );
      }
    },
  );

  test('responsive image serializes only the authored selection as src', () {
    final props =
        MpResponsiveImage(
              variants: const {
                MpImageVariant.full: 'hero.full.webp',
                MpImageVariant.thumb: 'hero.thumb.webp',
              },
              preferred: MpImageVariant.thumb,
              semanticLabel: 'Banner',
            ).toJson()['props']
            as Map;
    expect(props['source'], 'asset');
    expect(props['src'], 'hero.thumb.webp');
    expect(props['preferredVariant'], 'thumb');
    expect(props['variants'], {
      'full': 'hero.full.webp',
      'thumb': 'hero.thumb.webp',
    });
    expect(props['semanticLabel'], 'Banner');
  });

  test('responsive image checks every path and requires a declared choice', () {
    for (final variants in <Map<MpImageVariant, String>>[
      {},
      {MpImageVariant.full: 'hero.webp'},
      for (final path in [
        '../bad.png',
        'https://test/a',
        '{{state.path}}',
        '/a',
        'a%2Fb',
      ])
        {MpImageVariant.thumb: 'ok.png', MpImageVariant.full: path},
    ]) {
      expect(
        () => MpResponsiveImage(
          variants: variants,
          preferred: MpImageVariant.thumb,
        ),
        throwsArgumentError,
      );
    }
  });

  test('serializes responsive image sizing and validates bounds', () {
    const url = 'https://example.org/food.png';
    final props =
        MpImage(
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
    expect(() => MpImage(src: url, aspectRatio: 0), throwsArgumentError);
    expect(
      () => MpImage(src: url, medium: const MpImageSize()),
      throwsArgumentError,
    );
    expect(
      () => MpImage(src: url, thumbnailSrc: 'http://bad.org'),
      throwsArgumentError,
    );
    expect(() => MpImage(src: url, borderRadius: 513), throwsArgumentError);
  });

  test('images reject sensitive headers and unsafe sources', () {
    for (final name in ['Authorization', 'cookie', 'Host', 'X-Api-Key']) {
      expect(
        () => MpImage(src: 'https://example.org/a', headers: {name: 'value'}),
        throwsArgumentError,
      );
    }
    for (final src in [
      'http://127.evil.org/image',
      'file:///x.png',
      '../secret.png',
      'https://u:p@example.org/x',
    ]) {
      expect(() => MpImage(src: src), throwsArgumentError);
    }
  });

  test('image styling serializes only non-default presentation values', () {
    final node = MpImage(
      src: 'https://example.com/food.png',
      alignment: MpImageAlignment.bottomRight,
      borderRadius: 16,
      opacity: 0.75,
    );

    expect(node.toJson()['props'], containsPair('alignment', 'bottomRight'));
    expect(node.toJson()['props'], containsPair('borderRadius', 16));
    expect(node.toJson()['props'], containsPair('opacity', 0.75));
    expect(
      MpImage(src: 'https://example.com/a.png').toJson()['props'],
      isNot(contains('alignment')),
    );
  });

  test('image opacity is bounded', () {
    expect(
      () => MpImage(src: 'https://example.com/a.png', opacity: 1.1),
      throwsArgumentError,
    );
  });
}
