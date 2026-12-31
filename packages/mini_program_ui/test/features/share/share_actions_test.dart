import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('share open serializes text, URL, media, and state options', () {
    expect(
      MpShare.open(
        title: 'Send photo',
        text: 'Captured from the mini-program',
        url: 'https://example.com/photo',
        mediaRefs: const <String>['{{state.photo.media_ref}}'],
        targetState: 'share.result',
        statusState: 'share.status',
        errorState: 'share.error',
        requestId: 'share-photo',
      ).toJson(),
      <String, Object?>{
        'type': 'share.open',
        'props': <String, Object?>{
          'title': 'Send photo',
          'text': 'Captured from the mini-program',
          'url': 'https://example.com/photo',
          'mediaRefs': <String>['{{state.photo.media_ref}}'],
          'targetState': 'share.result',
          'statusState': 'share.status',
          'errorState': 'share.error',
          'requestId': 'share-photo',
        },
      },
    );
  });

  test('share accepts a bound media list and fire-and-forget text', () {
    expect(
      MpShare.open(mediaRefs: '{{state.photos}}').toJson(),
      <String, Object?>{
        'type': 'share.open',
        'props': <String, Object?>{'mediaRefs': '{{state.photos}}'},
      },
    );
    expect(MpShare.open(text: 'Hello').toJson(), isNotEmpty);
  });

  test('share rejects absent content, unsafe URLs, and oversized media', () {
    expect(() => MpShare.open(title: 'Only a title'), throwsArgumentError);
    expect(() => MpShare.open(url: 'http://example.com'), throwsArgumentError);
    expect(
      () => MpShare.open(mediaRefs: List<String>.filled(11, 'media')),
      throwsArgumentError,
    );
    expect(
      () => MpShare.open(text: 'Hello', targetState: 'share..result'),
      throwsArgumentError,
    );
  });
}
