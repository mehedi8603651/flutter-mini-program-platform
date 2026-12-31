import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('math nodes serialize style, explicit newlines, and TeX unchanged', () {
    const paragraph =
        'একটি ফাংশন।\n'
        r'যেমন \(x^2\)';
    expect(MpMathText(paragraph, fontSize: 20, lineHeight: 1.4).toJson(), {
      'type': 'mathText',
      'props': {'data': paragraph, 'size': 20, 'lineHeight': 1.4},
      'children': [],
    });
    final formula = MpFormula(r'\frac{x}{2}', color: '#155E54').toJson();
    expect(formula['type'], 'formula');
    expect(formula['props'], {
      'data': r'\frac{x}{2}',
      'color': '#155E54',
      'align': 'center',
    });
    expect(() => MpFormula('x' * 4097), throwsArgumentError);
  });

  test('canvas serializes bounded drawing commands and semantic bindings', () {
    final node = MpCanvas(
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
    expect(() => MpCanvas(commands: []), throwsArgumentError);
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
    final remove = MpState.set('cart.removed', true);
    final node = MpGesture(
      onSwipeLeft: remove,
      swipeLeftLabel: 'Remove item',
      child: MpTransform(
        translateX: '{{gesture.delta}}',
        child: MpText('Item'),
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
    expect(() => MpGesture(child: MpText('Empty')), throwsArgumentError);
    expect(
      () => MpGesture(
        child: MpText('Item'),
        onSwipeLeft: remove,
        dragAxis: 'vertical',
      ),
      throwsArgumentError,
    );
    expect(
      () => MpTransform(child: MpText('Item'), scale: 0),
      throwsArgumentError,
    );
    expect(
      () => MpTransform(child: MpText('Item'), rotationDegrees: 'forty'),
      throwsArgumentError,
    );
  });

  test('scroll sections and motion serialize and check their bounds', () {
    final item = MpText('{{item.name}}');
    final view = MpScrollSections(
      scrollKey: 'menu',
      sections: [
        MpPinnedHeader(child: MpText('Categories')),
        MpSliverGrid(
          source: '{{state.items}}',
          itemKeyPath: 'id',
          itemExtent: 120,
          itemTemplate: MpAnimatedOpacity(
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
      () => MpSliverList(source: 'literal', itemTemplate: item),
      throwsArgumentError,
    );
    expect(
      () => MpAnimatedOpacity(opacity: 2, child: item),
      throwsArgumentError,
    );
    expect(
      () => MpAnimatedSize(child: item, durationMs: 1001),
      throwsArgumentError,
    );
  });

  test('design theme and container serialize bounded decoration values', () {
    final theme = MpTheme(
      spacing: {'card': 16},
      radii: {'card': 21},
      child: MpContainer(
        clip: true,
        gradient: const MpLinearGradient(
          colors: ['primary', '#112233'],
          direction: MpGradientDirection.diagonal,
        ),
        shadows: const [MpBoxShadow(offsetX: -4)],
        child: MpText('Design'),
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
      () => MpTheme(
        radii: {'control': double.infinity},
        child: MpText('Invalid'),
      ),
      throwsArgumentError,
    );
    expect(
      () => MpContainer(
        gradient: const MpLinearGradient(colors: ['primary']),
        child: MpText('Invalid'),
      ),
      throwsArgumentError,
    );
  });

  test('collection builders serialize optional stable item field paths', () {
    final row = MpText('{{item.name}}');
    final nodes = [
      MpRepeat(
        source: '{{state.rows}}',
        itemTemplate: row,
        itemKeyPath: ' meta.id ',
      ),
      MpForEach(
        source: '{{state.rows}}',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
      ),
      MpBackendBuilder(
        requestId: 'records',
        endpoint: 'items',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
      ),
      MpPagedBackendBuilder(
        requestId: 'paged',
        endpoint: 'items',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
      ),
      MpLazy.chunk(
        id: 'chunk',
        itemTemplate: row,
        itemKeyPath: 'meta.id',
        initialActions: [MpState.set('rows', [])],
        loadMoreActions: [MpState.set('rows', [])],
        itemsState: 'rows',
      ),
    ];
    for (final node in nodes) {
      expect(node.props['itemKeyPath'], 'meta.id');
    }
    expect(
      () => MpRepeat(
        source: '{{state.rows}}',
        itemTemplate: row,
        itemKeyPath: '{{item.id}}',
      ),
      throwsArgumentError,
    );
  });

  test('the supported barrel exposes the stable authoring surface', () {
    const namespaces = <Type>[
      MpAction,
      MpAuth,
      MpBackend,
      MpCache,
      MpData,
      MpFile,
      MpLocation,
      MpMath,
      MpNavigation,
      MpRouter,
      MpSearch,
      MpState,
      MpTimer,
      MpLazy,
      MpSkeleton,
      MpDrawer,
      MpSheet,
      MpDialog,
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
    expect(MpCache.data, isA<MpCacheBucketActions>());
    expect(program.buildScreensJson(), contains('home'));
    expect(document.toJson()['schemaVersion'], 2);
    expect(buildWriter, isNotNull);
    expect(MpImageSource.asset.wireName, 'asset');
    expect(MpImageFit.cover.wireName, 'cover');
    expect(MpSkeletonVariant.box.name, 'box');
    expect(MpSchema.schemaVersion, 2);
  });
}
