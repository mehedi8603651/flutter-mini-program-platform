import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:test/test.dart';

void main() {
  test('new wire actions raise the runtime floor only when used', () {
    expect(
      MpRuntime.inspect([
        {'type': 'realtime.connect'},
      ]).minimum.toString(),
      '2.2.0',
    );
    expect(
      MpRuntime.inspect([
        {'type': 'backend.query'},
      ]).minimum.toString(),
      '1.0.0',
    );
  });
  test('WSS preserves prefix and rejects URL overrides', () {
    final base = Uri.parse('https://api.example.org:8443/v1');
    expect(
      MpRealtimeWire.resolve(base, '/ws/room').toString(),
      'wss://api.example.org:8443/v1/ws/room',
    );
    for (final path in [
      '//other',
      'wss://other',
      '/../x',
      '/ws/%2e%2e',
      '/ws?a=b',
      '/ws#x',
      '/a//b',
      r'/a\b',
      '/a/./b',
      '/ws/{{state.id}}',
    ]) {
      expect(
        () => MpRealtimeWire.resolve(base, path),
        throwsFormatException,
        reason: path,
      );
    }
    for (final url in [
      'http://localhost',
      'https://user@x',
      'https://x/?token=x',
      'https://x/#frag',
    ]) {
      expect(
        () => MpRealtimeWire.resolve(Uri.parse(url), '/ws'),
        throwsFormatException,
      );
    }
  });
  test('only bounded inert event envelopes are accepted', () {
    expect(
      MpRealtimeWire.decode(
        '{"event":"chat.message","data":{"body":"hi"}}',
      ).event,
      'chat.message',
    );
    for (final input in [
      '{}',
      '{"event":"a","data":{},"type":"state.set"}',
      '{"event":"a","data":{"access_token":"a"}}',
      '{"event":"bad name","data":{}}',
      '{"event":"a","data":1e500}',
    ]) {
      expect(() => MpRealtimeWire.decode(input), throwsFormatException);
    }
  });
}
