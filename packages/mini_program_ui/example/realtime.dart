import 'dart:convert';

import 'package:mini_program_ui/mini_program_ui.dart';

/// Build a screen for the protocol in docs/realtime.md. The host must grant
/// /ws/orders and the order.refresh send event for this mini-program ID.
void main() {
  final program = MpProgram(
    screens: {
      'orders': () => MpPage(
        child: MpColumn(
          spacing: 12,
          children: [
            MpText('Connection {{state.live.status}}'),
            MpText('Order {{state.live.order.number}}'),
            MpText('Status {{state.live.order.status}}'),
            MpButton(
              label: 'Follow orders',
              onPressed: MpRealtime.connect(
                channel: 'orders',
                endpoint: '/ws/orders',
                statusState: 'live.status',
                subscriptions: {'order.updated': 'live.order'},
              ),
            ),
            MpButton(
              label: 'Request latest order',
              onPressed: MpRealtime.send(
                channel: 'orders',
                event: 'order.refresh',
                data: const {},
              ),
            ),
            MpButton(
              label: 'Stop updates',
              onPressed: MpRealtime.disconnect(channel: 'orders'),
            ),
          ],
        ),
      ),
    },
  );
  print(const JsonEncoder.withIndent('  ').convert(program.buildScreensJson()));
}
