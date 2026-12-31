import 'package:mini_program_ui/mini_program_ui.dart';

MpNode buildRechargeHome() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('Recharge'),
      MpText('Choose a simple prepaid bundle from an Mp-only screen.'),
      MpSizedBox(height: 16),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpHeading('Saved number'),
            MpText('+880 17XX XXXXXX'),
            MpText('Operator: Demo Mobile'),
          ],
        ),
      ),
      MpSizedBox(height: 16),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpHeading('Recommended bundles'),
            MpListTile(
              title: 'Talktime BDT 100',
              subtitle: 'Instant balance recharge',
              leadingIcon: 'star',
              badge: 'Popular',
            ),
            MpListTile(
              title: 'Data 5 GB',
              subtitle: '7 days internet pack',
              leadingIcon: 'gift',
              badge: 'BDT 129',
            ),
            MpListTile(
              title: 'Combo saver',
              subtitle: 'Talktime, SMS, and data bundle',
              leadingIcon: 'check',
              badge: 'BDT 199',
            ),
          ],
        ),
      ),
      MpSizedBox(height: 16),
      MpPrimaryButton(
        label: 'Continue',
        onPressed: MpRouter.pushNamed('confirm'),
      ),
    ],
  );
}
