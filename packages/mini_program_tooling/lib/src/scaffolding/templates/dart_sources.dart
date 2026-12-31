String buildScaffoldBuildScript() => '''
import 'package:mini_program_ui/mini_program_ui.dart';

import '../mp/program.dart';

Future<void> main(List<String> arguments) async {
  await writeMpBuildOutput(miniProgram, arguments: arguments);
}
''';

String buildScaffoldProgram({
  required String entryScreenId,
  required String detailsScreenId,
  required String homeFunctionName,
  required String detailsFunctionName,
}) =>
    '''
import 'package:mini_program_ui/mini_program_ui.dart';

import 'screens/$detailsScreenId.dart';
import 'screens/$entryScreenId.dart';

final miniProgram = MpProgram(
  initialRoute: '/home',
  routes: [
    MpRoute(name: 'home', path: '/home', screenId: '$entryScreenId', screen: $homeFunctionName),
    MpRoute(name: 'details', path: '/details', screenId: '$detailsScreenId', screen: $detailsFunctionName),
  ],
);
''';

String buildScaffoldHomeScreen({
  required String title,
  required List<String> capabilities,
  required String detailsScreenId,
  required String homeFunctionName,
  required bool withMockBackend,
}) {
  final capabilitiesLabel = capabilities.join(', ');
  return '''
import 'package:mini_program_ui/mini_program_ui.dart';

MpNode $homeFunctionName() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('$title profile starter'),
      MpText(
        'Start from a lightweight Mp JSON flow. Replace this copy and data '
        'shape with your business case, then publish the same JSON to any '
        'public static artifact host.',
      ),
      MpSizedBox(height: 12),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpText('Starter capabilities: $capabilitiesLabel'),
          ],
        ),
      ),
${withMockBackend ? buildScaffoldBackendUiSection() : ''}
      MpHeading('Publisher account'),
      MpAuthBuilder(
        loading: MpText('Checking saved sign-in...'),
        signedOut: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpText('Sign in to load publisher data from the runtime API.'),
              MpPrimaryButton(
                label: 'Sign in with email',
                onPressed: MpAuth.showEmailAuth(),
              ),
            ],
          ),
        ),
        signedIn: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpText('Signed in as {{auth.user.email}}'),
              MpSecondaryButton(
                label: 'Sign out',
                onPressed: MpAuth.signOut(),
              ),
            ],
          ),
        ),
        error: MpText('{{auth.message}}'),
      ),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpHeading('Preview User'),
            MpText('Email: preview.user@example.com'),
            MpText('Tier: $title starter'),
            MpText('Status: Ready for your real profile fields'),
          ],
        ),
      ),
      MpPrimaryButton(
        label: 'Open profile details',
        onPressed: MpRouter.pushNamed('details'),
      ),
      MpText(
        'Keep the default starter simple: one internal route from home to '
        'details, then grow the flow around your real use case.',
      ),
    ],
  );
}
''';
}

String buildScaffoldBackendUiSection() => '''
      MpHeading('Publisher API data'),
      MpBackendBuilder(
        requestId: 'home',
        endpoint: 'home/bootstrap',
        cacheTtlSeconds: 60,
        loading: MpText('Loading backend home data...'),
        error: MpText('{{backend.home.message}}'),
        child: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpImage(src: '{{backend.home.data.imageUrl}}'),
              MpHeading('{{backend.home.data.title}}'),
              MpText('{{backend.home.data.subtitle}}'),
              MpText('{{backend.home.data.user.summary}}'),
            ],
          ),
        ),
      ),
      MpHeading('Paged coupons'),
      MpPagedBackendBuilder(
        requestId: 'coupons',
        endpoint: 'coupons/page',
        limit: 2,
        loading: MpText('Loading coupons...'),
        loadingMore: MpText('Loading more coupons...'),
        empty: MpText('No coupons yet.'),
        error: MpText('{{backend.coupons.message}}'),
        end: MpText('No more coupons.'),
        itemTemplate: MpCard(
          child: MpColumn(
            children: <MpNode>[
              MpImage(src: '{{item.imageUrl}}'),
              MpHeading('{{item.title}}'),
              MpText('{{item.description}}'),
            ],
          ),
        ),
        loadMore: MpSecondaryButton(
          label: 'Load more coupons',
          onPressed: MpBackend.loadMore(requestId: 'coupons'),
        ),
      ),
''';

String buildScaffoldDetailsScreen({
  required String title,
  required String detailsFunctionName,
}) =>
    '''
import 'package:mini_program_ui/mini_program_ui.dart';

MpNode $detailsFunctionName() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('$title details'),
      MpText(
        'This screen proves Mp navigation without host app route code. Add '
        'real settings, claim history, support, or account details here.',
      ),
      MpCard(
        child: MpColumn(
          children: <MpNode>[
            MpHeading('Next customization'),
            MpText('Replace the preview copy with your production model.'),
          ],
        ),
      ),
      MpSecondaryButton(
        label: 'Back',
        onPressed: MpRouter.pop(),
      ),
    ],
  );
}
''';
