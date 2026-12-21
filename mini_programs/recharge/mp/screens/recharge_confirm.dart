import 'package:mini_program_ui/mini_program_ui.dart';

MpNode buildRechargeConfirm() {
  return Mp.column(
    children: <MpNode>[
      Mp.heading('Confirm recharge'),
      Mp.card(
        child: Mp.column(
          children: <MpNode>[
            Mp.heading('Selected bundle'),
            Mp.text('Combo saver'),
            Mp.text('Talktime, SMS, and data bundle'),
            Mp.text('Payable amount: BDT 199'),
          ],
        ),
      ),
      Mp.sizedBox(height: 16),
      Mp.text(
        'Actual payment execution should stay native or on the publisher API; '
        'this mini-program only owns the portable UI.',
      ),
      Mp.sizedBox(height: 16),
      Mp.primaryButton(
        label: 'Review demo order',
        action: Mp.dialog(
          title: 'Confirm BDT 199 bundle?',
          message: 'This demo does not charge your account.',
          confirmLabel: 'Confirm demo',
          cancelLabel: 'Cancel',
          onConfirm: Mp.router.pop(result: {'confirmed': true}),
        ),
      ),
      Mp.secondaryButton(label: 'Back to bundles', action: Mp.router.pop()),
    ],
  );
}
