import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('math nodes serialize style, explicit newlines, and TeX unchanged', () {
    const paragraph =
        'একটি ফাংশন।\n'
        r'যেমন \(x^2\)';
    expect(Mp.mathText(paragraph, size: 20, lineHeight: 1.4).toJson(), {
      'type': 'mathText',
      'props': {'data': paragraph, 'size': 20, 'lineHeight': 1.4},
      'children': [],
    });
    final formula = Mp.formula(r'\frac{x}{2}', color: '#155E54').toJson();
    expect(formula['type'], 'formula');
    expect(formula['props'], {
      'data': r'\frac{x}{2}',
      'color': '#155E54',
      'align': 'center',
    });
    expect(() => Mp.formula('x' * 4097), throwsArgumentError);
  });

  test('canvas serializes bounded drawing commands and semantic bindings', () {
    final node = Mp.canvas(
      semanticLabel: 'Delivery progress',
      semanticValue: '{{state.percent}}%',
      commands: [
        MpDraw.arc(
          x: 50,
          y: 50,
          radius: 40,
          startDegrees: -90,
          sweepDegrees: '{{state.sweep}}',
          stroke: 'primary',
          strokeWidth: 8,
        ),
      ],
    );
    expect(node.toJson()['props'], {
      'viewWidth': 100,
      'viewHeight': 100,
      'semanticLabel': 'Delivery progress',
      'semanticValue': '{{state.percent}}%',
      'commands': [
        {
          'type': 'arc',
          'x': 50,
          'y': 50,
          'radius': 40,
          'startDegrees': -90,
          'sweepDegrees': '{{state.sweep}}',
          'stroke': 'primary',
          'strokeWidth': 8,
        },
      ],
    });
    expect(() => Mp.canvas(commands: []), throwsArgumentError);
    expect(() => MpDraw.circle(x: 0, y: 0, radius: 5), throwsArgumentError);
    expect(
      () => MpDraw.circle(x: 0, y: 0, radius: double.infinity, fill: 'primary'),
      throwsArgumentError,
    );
    expect(
      () => MpDraw.path(
        points: const [MpCanvasPoint(0, 0), MpCanvasPoint(1, 1)],
        fill: 'primary',
      ),
      throwsArgumentError,
    );
  });

  test('gestures and transforms serialize actions and bounded bindings', () {
    final remove = Mp.state.set('cart.removed', true);
    final node = Mp.gesture(
      onSwipeLeft: remove,
      swipeLeftLabel: 'Remove item',
      child: Mp.transform(
        translateX: '{{gesture.delta}}',
        child: Mp.text('Item'),
      ),
    );
    expect(node.toJson()['props'], {
      'dragAxis': 'horizontal',
      'swipeThreshold': 64,
      'onSwipeLeft': remove.toJson(),
      'swipeLeftLabel': 'Remove item',
    });
    expect(node.children.single.props['translateX'], '{{gesture.delta}}');
    expect(node.children.single.props['scale'], 1);
    expect(() => Mp.gesture(child: Mp.text('Empty')), throwsArgumentError);
    expect(
      () => Mp.gesture(
        child: Mp.text('Item'),
        onSwipeLeft: remove,
        dragAxis: 'vertical',
      ),
      throwsArgumentError,
    );
    expect(
      () => Mp.transform(child: Mp.text('Item'), scale: 0),
      throwsArgumentError,
    );
    expect(
      () => Mp.transform(child: Mp.text('Item'), rotationDegrees: 'forty'),
      throwsArgumentError,
    );
  });

  test('scroll sections and motion serialize and check their bounds', () {
    final item = Mp.text('{{item.name}}');
    final view = Mp.scrollSections(
      scrollKey: 'menu',
      sections: [
        Mp.pinnedHeader(child: Mp.text('Categories')),
        Mp.sliverGrid(
          source: '{{state.items}}',
          itemKeyPath: 'id',
          itemExtent: 120,
          itemTemplate: Mp.animatedOpacity(
            opacity: '{{item.opacity}}',
            child: item,
          ),
        ),
      ],
    );
    final json = view.toJson();
    final sections = json['children'] as List;
    expect(json['props'], {'scrollKey': 'menu'});
    expect(sections.first['type'], 'pinnedHeader');
    expect(sections.last['props'], {
      'source': '{{state.items}}',
      'itemKeyPath': 'id',
      'limit': 100,
      'spacing': 8,
      'columns': 2,
      'itemExtent': 120,
      'itemTemplate': {
        'type': 'animatedOpacity',
        'props': {'opacity': '{{item.opacity}}', 'durationMs': 200},
        'children': [item.toJson()],
      },
    });
    expect(
      () => Mp.sliverList(source: 'literal', itemTemplate: item),
      throwsArgumentError,
    );
    expect(
      () => Mp.animatedOpacity(opacity: 2, child: item),
      throwsArgumentError,
    );
    expect(
      () => Mp.animatedSize(child: item, durationMs: 1001),
      throwsArgumentError,
    );
  });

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
