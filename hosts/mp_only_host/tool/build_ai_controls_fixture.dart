import 'dart:convert';
import 'dart:io';

import 'package:mini_program_ui/mini_program_ui.dart';

/// Ordinary authoring APIs exercise editable, modal, calendar and scroll UI.
/// There are no model instructions or AI-specific node descriptions here.
Future<void> main() async {
  final program = MpProgram(
    initialRoute: '/home',
    routes: [
      MpRoute(
        name: 'home',
        path: '/home',
        screen: () => MpScrollView(
          child: MpForm(
            id: 'preferences',
            children: [
              MpHeading('Tea preferences'),
              MpSearchField(
                stateKey: 'search.query',
                label: 'Search products',
                maxLength: 80,
              ),
              MpDropdown(
                name: 'service',
                label: 'Service',
                initialValue: 'delivery',
                options: const [
                  MpOption(value: 'delivery', label: 'Delivery'),
                  MpOption(value: 'pickup', label: 'Pickup'),
                ],
              ),
              MpCheckbox(name: 'reusable', label: 'Use a reusable cup'),
              MpDateTime.dateField(
                stateKey: 'pickup.date',
                label: 'Pickup date',
                initialValue: '2026-10-26',
                minDate: '2026-10-01',
                maxDate: '2026-10-31',
              ),
              MpPrimaryButton(
                label: 'Review preferences',
                onPressed: MpDialog.custom(
                  child: MpColumn(
                    children: [
                      MpHeading('Preference review'),
                      MpStateBuilder(
                        keys: ['search.query', 'pickup.date'],
                        child: MpText(
                          'Search: {{state.search.query}}. Date: {{state.pickup.date}}.',
                        ),
                      ),
                      MpText(
                        'Service: {{form.service}}. Reusable cup: {{form.reusable}}.',
                      ),
                      MpPrimaryButton(
                        label: 'Close review',
                        onPressed: MpDialog.close(),
                      ),
                    ],
                  ),
                ),
              ),
              MpSecondaryButton(
                label: 'Browse catalog',
                onPressed: MpRouter.pushNamed('catalog'),
              ),
            ],
          ),
        ),
      ),
      MpRoute(
        name: 'catalog',
        path: '/catalog',
        screen: () => MpPage(
          child: MpPadding(
            all: 18,
            child: MpColumn(
              children: [
                MpHeading('Tea catalog'),
                MpSecondaryButton(
                  label: 'Back to preferences',
                  onPressed: MpRouter.pop(),
                ),
                MpExpanded(
                  child: MpScrollView(
                    child: MpColumn(
                      children: [
                        for (var i = 1; i <= 24; i++)
                          MpCard(
                            child: MpColumn(
                              children: [
                                MpText('Catalog item $i'),
                                MpSecondaryButton(
                                  label: 'Open item $i',
                                  onPressed: MpDialog.custom(
                                    child: MpColumn(
                                      children: [
                                        MpHeading('Catalog item $i details'),
                                        MpText(
                                          'This item is available for pickup.',
                                        ),
                                        MpPrimaryButton(
                                          label: 'Close details',
                                          onPressed: MpDialog.close(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
  final root = Directory('assets/mini_programs/mp_ai_controls_demo');
  await Directory('${root.path}/screens').create(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  for (final entry in program.buildScreensJson().entries) {
    await File(
      '${root.path}/screens/${entry.key}.json',
    ).writeAsString('${encoder.convert(entry.value)}\n');
  }
  await File('${root.path}/manifest.json').writeAsString(
    '${encoder.convert({'id': 'mp_ai_controls_demo', 'version': '2.0.0', 'entry': 'home', 'contractVersion': '1.0.0', 'sdkVersionRange': '>=2.0.0 <3.0.0', 'requiredCapabilities': <String>[], 'screenFormat': 'mp', 'screenSchemaVersion': 2})}\n',
  );
}
