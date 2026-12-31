import 'package:mini_program_ui/mini_program_ui.dart';

MpWidget buildMpProfileCenterDetails() => const _ProfileDetails();

class _ProfileDetails extends MpStatelessWidget {
  const _ProfileDetails();
  @override
  MpWidget build(MpContext context) {
    final name = MpStateField<String>('profile.name', initialValue: '');
    final draft = MpStateField<String>('profile_draft.name', initialValue: '');
    final dirty = MpStateField<bool>(
      'profile_draft.dirty',
      initialValue: false,
    );
    return MpStateScope(
      prefix: 'profile_draft',
      child: MpColumn(
        children: <MpWidget>[
          MpHeading('Mp profile details'),
          MpCard(
            child: MpColumn(
              children: <MpWidget>[
                MpText(
                  'Internal Mp navigation kept this flow inside the mini-program stack.',
                ),
                MpText(
                  'This fixture verifies that Mp screens can navigate without Stac.',
                ),
              ],
            ),
          ),
          MpSizedBox(height: 16),
          MpTextField(
            field: draft,
            label: 'New display name',
            maxLength: 48,
            onChanged: dirty.set(true),
          ),
          MpButton(
            label: 'Save for this session',
            enabledWhen: dirty,
            onPressed: MpAction.sequence([
              name.setFrom(draft),
              dirty.reset(),
              MpRouter.pop(result: {'updated': true}),
            ]),
          ),
          MpSecondaryButton(
            label: 'Back to Mp profile home',
            onPressed: MpRouter.pop(),
          ),
        ],
      ),
    );
  }
}
