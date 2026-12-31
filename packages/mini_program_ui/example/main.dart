import 'dart:convert';

import 'package:mini_program_ui/mini_program_ui.dart';

/// Run with dart run example/main.dart. The output contains no callbacks.
void main() {
  final count = MpStateField<int>('cart.count', initialValue: 0);
  final program = MpProgram(
    routes: [
      MpRoute(
        name: 'home',
        path: '/',
        screen: () => MpPage(
          child: MpInitialize(
            actions: [count.initialize()],
            child: Counter(count: count),
          ),
        ),
      ),
    ],
  );
  print(const JsonEncoder.withIndent('  ').convert(program.buildScreensJson()));
}

class Counter extends MpStatelessWidget {
  const Counter({required this.count});
  final MpStateField<int> count;

  @override
  MpWidget build(MpContext context) => MpColumn(
    children: [
      MpText.bind(count, fontSize: 24),
      MpButton(label: 'Add one', onPressed: count.assign(count.value + 1)),
      MpButton(label: 'Reset', onPressed: count.reset()),
    ],
  );
}
