import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('design theme and container serialize bounded decoration values', () {
    final theme = Mp.theme(
      spacing: {'card': 16},
      radii: {'card': 21},
      child: Mp.container(
        clip: true,
        gradient: const MpLinearGradient(
          colors: ['primary', '#112233'],
          direction: MpGradientDirection.diagonal,
        ),
        shadows: const [MpBoxShadow(offsetX: -4)],
        child: Mp.text('Design'),
      ),
    );
    expect(theme.props['spacing'], {'card': 16});
    expect(theme.props['radii'], {'card': 21});
    expect(theme.children.single.props['gradient'], {
      'colors': ['primary', '#112233'],
      'direction': 'diagonal',
    });
    expect(theme.children.single.props['clip'], isTrue);
    expect(
      () => Mp.theme(
        radii: {'control': double.infinity},
        child: Mp.text('Invalid'),
      ),
      throwsArgumentError,
    );
    expect(
      () => Mp.container(
        gradient: const MpLinearGradient(colors: ['primary']),
        child: Mp.text('Invalid'),
      ),
      throwsArgumentError,
    );
  });

  test('collection builders serialize optional stable item field paths', () {
    final row = Mp.text('{{item.name}}');
    final nodes = [
      Mp.repeat(
        source: '{{state.rows}}',
        itemTemplate: row,
        itemKeyPath: ' meta.id ',
      ),
      Mp.forEach(
        source: '{{state.rows}}',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
      ),
      Mp.backendBuilder(
        requestId: 'records',
        endpoint: 'items',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
      ),
      Mp.pagedBackendBuilder(
        requestId: 'paged',
        endpoint: 'items',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
      ),
      Mp.lazy.chunk(
        id: 'chunk',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
        initialActions: [Mp.state.set('rows', [])],
        loadMoreActions: [Mp.state.set('rows', [])],
        itemsState: 'rows',
      ),
    ];
    for (final node in nodes) {
      expect(node.props['itemKeyPath'], 'meta.id');
    }
    expect(
      () => Mp.repeat(
        source: '{{state.rows}}',
        itemTemplate: row,
        itemKeyPath: '{{item.id}}',
      ),
      throwsArgumentError,
    );
  });

  test('the supported barrel exposes the stable authoring surface', () {
    const namespaces = <Object>[
      MpActionActions(),
      MpAuthActions(),
      MpBackendActions(),
      MpCacheActions(),
      MpDataActions(),
      MpFileActions(),
      MpLocationActions(),
      MpMathActions(),
      MpNavigationActions(),
      MpRouterActions(),
      MpSearch(),
      MpStateActions(),
      MpTimer(),
      MpLazy(),
      MpSkeleton(),
      MpDrawerActions(),
      MpSheetActions(),
      MpDialogActions(),
    ];

    const option = MpOption(value: 'one', label: 'One');
    const breakpoints = MpResponsiveBreakpoints();
    final action = MpAction('state.clear');
    final node = MpNode('text', props: <String, Object?>{'data': 'Hello'});
    final program = MpProgram(
      screens: <String, MpScreenBuilder>{'home': () => node},
    );
    final document = MpScreenDocument(screenId: 'home', root: node);
    final buildWriter = writeMpBuildOutput;

    expect(namespaces, hasLength(18));
    expect(option.toJson(), <String, Object?>{'label': 'One', 'value': 'one'});
    expect(breakpoints.mediumMinWidth, 600);
    expect(action.type, 'state.clear');
    expect(Mp.cache.data, isA<MpCacheBucketActions>());
    expect(program.buildScreensJson(), contains('home'));
    expect(document.toJson()['schemaVersion'], 1);
    expect(buildWriter, isNotNull);
    expect(MpImageSource.asset.wireName, 'asset');
    expect(MpImageFit.cover.wireName, 'cover');
    expect(MpSkeletonVariant.box.name, 'box');
    expect(MpSchema.schemaVersion, 1);
  });
}
