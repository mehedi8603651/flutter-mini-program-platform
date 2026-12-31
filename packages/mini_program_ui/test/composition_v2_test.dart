import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('schema 2 emits nested slots and loading state', () {
    final button = MpButton(
      child: MpText('Buy'),
      loading: '{{state.busy}}',
      loadingChild: MpText('Pending'),
      onPressed: MpRouter.pop(),
      style: const MpButtonStyle(pressedColor: '#234567'),
    );
    final json = MpProgram(
      screens: {'home': () => button},
    ).buildScreensJson()['home']!;
    expect(json['schemaVersion'], 2);
    expect(button.props['loading'], '{{state.busy}}');
    expect(
      (button.props['slots'] as Map).keys,
      containsAll(['child', 'loadingChild']),
    );
  });
  test('ambiguous button and invalid animation are rejected', () {
    expect(
      () => MpButton(
        label: 'Buy',
        child: MpText('Buy'),
        onPressed: MpRouter.pop(),
      ),
      throwsArgumentError,
    );
    expect(
      () => MpAnimatedScale(scale: -1, child: MpText('x')),
      throwsArgumentError,
    );
  });
}
