import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test(
    'realtime authoring produces static channels with bindable payloads',
    () {
      expect(
        MpRealtime.connect(
          channel: 'room',
          endpoint: '/ws',
          statusState: 'chat.status',
        ).toJson(),
        {
          'type': 'realtime.connect',
          'props': {
            'channel': 'room',
            'endpoint': '/ws',
            'statusState': 'chat.status',
          },
        },
      );
      expect(
        MpRealtime.subscribe(
          channel: 'room',
          event: 'message',
          targetState: 'chat.messages',
          maxItems: 25,
        ).props['maxItems'],
        25,
      );
      expect(
        MpRealtime.send(
          channel: 'room',
          event: 'message',
          data: {'body': '{{state.text}}'},
        ).props['data'],
        {'body': '{{state.text}}'},
      );
      expect(
        MpRealtime.unsubscribe(channel: 'room', event: 'message').type,
        'realtime.unsubscribe',
      );
      expect(
        MpRealtime.disconnect(channel: 'room').type,
        'realtime.disconnect',
      );
    },
  );
  test('invalid grants and unsafe targets fail at authoring time', () {
    expect(
      () => MpRealtime.connect(channel: 'room', endpoint: 'https://other'),
      throwsArgumentError,
    );
    expect(
      () => MpRealtime.subscribe(
        channel: 'room',
        event: 'message',
        targetState: 'auth.token',
      ),
      throwsArgumentError,
    );
    expect(
      () => MpRealtime.subscribe(
        channel: 'room',
        event: 'message',
        targetState: 'room',
        maxItems: 0,
      ),
      throwsArgumentError,
    );
    expect(
      () =>
          MpRealtime.send(channel: 'room', event: '{{state.event}}', data: {}),
      throwsArgumentError,
    );
  });
}
