import 'package:mini_program_ui/mini_program_ui.dart';

MpNode buildRechargeConfirm() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('Confirm recharge'),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpHeading('Selected bundle'),
            MpText('Combo saver'),
            MpText('Talktime, SMS, and data bundle'),
            MpText('Payable amount: BDT 199'),
          ],
        ),
      ),
      MpSizedBox(height: 16),
      MpText(
        'Actual payment execution should stay native or on the publisher API; '
        'this mini-program only owns the portable UI.',
      ),
      MpSizedBox(height: 16),
      MpPrimaryButton(
        label: 'Review demo order',
        onPressed: MpDialog.show(
          title: 'Confirm BDT 199 bundle?',
          message: 'This demo does not charge your account.',
          confirmLabel: 'Confirm demo',
          cancelLabel: 'Cancel',
          onConfirm: MpRouter.pop(result: {'confirmed': true}),
        ),
      ),
      MpSecondaryButton(label: 'Back to bundles', onPressed: MpRouter.pop()),
    ],
  );
}
