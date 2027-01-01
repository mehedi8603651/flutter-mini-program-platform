import 'package:mini_program_contracts/mini_program_contracts.dart';

import 'socket.dart';

/// Host grants are indexed by mini-program ID. Missing entries are denied.
final class MiniProgramRealtimeConfig {
  MiniProgramRealtimeConfig({
    required Map<String, MiniProgramRealtimePolicy> apps,
    this.dialer,
  }) : apps = Map.unmodifiable(apps);

  final Map<String, MiniProgramRealtimePolicy> apps;
  final MiniProgramRealtimeDialer? dialer;
}

/// Per mounted mini-program. Endpoints are exact Publisher API paths.
/// Channels are receive-only unless the host explicitly grants send events.
final class MiniProgramRealtimePolicy {
  MiniProgramRealtimePolicy({
    required Set<String> endpoints,
    Set<String> sendEvents = const {},
    this.maxChannels = 2,
    this.maxAttemptsPerMinute = 24,
    this.maxSubscriptions = 16,
    this.maxMessageBytes = 32768,
    this.maxEventsPerSecond = 30,
    this.maxRetries = 5,
  }) : endpoints = Set.unmodifiable(endpoints),
       sendEvents = Set.unmodifiable(sendEvents) {
    if (endpoints.isEmpty ||
        !endpoints.every(MpRealtimeWire.validEndpoint) ||
        !sendEvents.every(MpRealtimeWire.validName) ||
        maxAttemptsPerMinute < 1 ||
        maxAttemptsPerMinute > 120 ||
        maxChannels < 1 ||
        maxChannels > 8 ||
        maxSubscriptions < 1 ||
        maxSubscriptions > 32 ||
        maxMessageBytes < 1 ||
        maxMessageBytes > 65536 ||
        maxEventsPerSecond < 1 ||
        maxEventsPerSecond > 120 ||
        maxRetries < 0 ||
        maxRetries > 8) {
      throw ArgumentError('Invalid realtime host policy.');
    }
  }
  final Set<String> endpoints;
  final Set<String> sendEvents;
  final int maxChannels;
  final int maxAttemptsPerMinute;
  final int maxSubscriptions;
  final int maxMessageBytes;
  final int maxEventsPerSecond;
  final int maxRetries;
}
