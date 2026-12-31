import 'package:mini_program_ui/mini_program_ui.dart';

MpNode buildMpProfileCenterHome() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('Mp Profile Center'),
      MpText('A lightweight Mp JSON fixture rendered by mini_program_sdk.'),
      MpSizedBox(height: 16),
      MpImage(
        src: 'https://picsum.photos/seed/mp_profile_center/640/320',
        alt: 'Profile workspace image',
      ),
      MpSizedBox(height: 16),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpHeading('Portable Mp profile'),
            MpText(
              'This screen is authored with Mp.* and bundled as versioned Mp JSON.',
            ),
            MpText('Fixture id: mp_profile_center'),
            MpCondition(
              condition: '{{route.result.updated}}',
              whenTrue: MpText('Saved display name: {{state.profile.name}}'),
            ),
          ],
        ),
      ),
      MpSizedBox(height: 16),
      MpPrimaryButton(
        label: 'Open Mp profile details',
        onPressed: MpRouter.pushNamed('details'),
      ),
    ],
  );
}
