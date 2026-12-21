import 'package:mini_program_ui/mini_program_ui.dart';

MpNode buildMpProfileCenterDetails() {
  return Mp.stateScope(
    prefix: 'profile_draft',
    child: Mp.column(
      children: <MpNode>[
        Mp.heading('Mp profile details'),
        Mp.card(
          child: Mp.column(
            children: <MpNode>[
              Mp.text(
                'Internal Mp navigation kept this flow inside the mini-program stack.',
              ),
              Mp.text(
                'This fixture verifies that Mp screens can navigate without Stac.',
              ),
            ],
          ),
        ),
        Mp.sizedBox(height: 16),
        Mp.stateTextField(
          stateKey: 'profile_draft.name',
          label: 'New display name',
          maxLength: 48,
          onChanged: Mp.state.set('profile_draft.dirty', true),
        ),
        Mp.button(
          label: 'Save for this session',
          enabled: '{{state.profile_draft.dirty}}',
          action: Mp.action.sequence([
            Mp.state.set('profile.name', '{{state.profile_draft.name}}'),
            Mp.state.set('profile_draft.dirty', false),
            Mp.router.pop(result: {'updated': true}),
          ]),
        ),
        Mp.secondaryButton(
          label: 'Back to Mp profile home',
          action: Mp.router.pop(),
        ),
      ],
    ),
  );
}
