import 'package:mini_program_ui/src/features/shared/presentation_validation.dart';
import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  group('MpProgram validation', () {
    test('rejects an empty screen registry', () {
      expect(
        () => MpProgram(screens: const <String, MpScreenBuilder>{}),
        throwsArgumentError,
      );
    });

    test('rejects invalid screen IDs', () {
      expect(
        () => MpProgram(
          screens: <String, MpScreenBuilder>{'CouponHome': () => MpText('Hi')},
        ),
        throwsArgumentError,
      );
      expect(
        () => MpProgram(
          screens: <String, MpScreenBuilder>{'coupon-home': () => MpText('Hi')},
        ),
        throwsArgumentError,
      );
    });

    test('rejects empty action and node types', () {
      expect(() => MpAction(''), throwsArgumentError);
      expect(() => MpNode(''), throwsArgumentError);
    });

    test('requires sizedBox to define at least one dimension', () {
      expect(() => MpSizedBox(), throwsArgumentError);
    });

    test('text style helpers reject invalid configuration', () {
      expect(() => MpText(''), throwsArgumentError);
      expect(() => MpHeading(''), throwsArgumentError);
      expect(() => MpText('Hi', fontSize: 0), throwsArgumentError);
      expect(() => MpText('Hi', color: '#FFF'), throwsArgumentError);
      expect(() => widgetTextWeight('heavy'), throwsArgumentError);
      expect(() => widgetTextAlign('middle'), throwsArgumentError);
      expect(() => widgetTextOverflow('truncate'), throwsArgumentError);
      expect(() => MpText('Hi', maxLines: 0), throwsArgumentError);
      expect(() => MpText('Hi', lineHeight: 0), throwsArgumentError);
      expect(() => widgetTextDirection('both'), throwsArgumentError);
      expect(() => MpText('Hi', locale: 'en_us'), throwsArgumentError);
      expect(() => MpText('Hi', variant: ''), throwsArgumentError);
      expect(() => MpHeading('Hi', level: 0), throwsArgumentError);
      expect(() => MpHeading('Hi', level: 7), throwsArgumentError);
    });

    test('lightweight theme helpers reject invalid configuration', () {
      expect(
        () => MpTheme(
          colors: const <String, String>{'primary': '#FFF'},
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          colors: const <String, String>{'bad-token': '#FFFFFF'},
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          typography: const <String, Map<String, Object?>>{
            '': <String, Object?>{'size': 16},
          },
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          typography: const <String, Map<String, Object?>>{
            'title': <String, Object?>{'size': 0},
          },
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          typography: const <String, Map<String, Object?>>{
            'title': <String, Object?>{'weight': 'heavy'},
          },
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          typography: const <String, Map<String, Object?>>{
            'title': <String, Object?>{'lineHeight': 0},
          },
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          typography: const <String, Map<String, Object?>>{
            'title': <String, Object?>{'color': 'bad-token'},
          },
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTheme(
          typography: const <String, Map<String, Object?>>{
            'title': <String, Object?>{'fontFamily': 'file:///Inter'},
          },
          child: MpText('Hi'),
        ),
        throwsArgumentError,
      );
    });

    test('async image helpers reject invalid configuration', () {
      expect(() => MpImage(src: ''), throwsArgumentError);
      expect(
        () => MpImage(src: 'assets/logo.png', width: 0),
        throwsArgumentError,
      );
      expect(
        () => MpImage(src: 'assets/logo.png', height: -1),
        throwsArgumentError,
      );
      expect(
        () => MpImage(
          src: 'assets/logo.png',
          headers: const <String, String>{'': 'ok'},
        ),
        throwsArgumentError,
      );
      expect(
        () => MpImage(
          src: 'assets/logo.png',
          headers: const <String, String>{'x-test': ''},
        ),
        throwsArgumentError,
      );
      expect(
        () => MpImage(src: 'assets/logo.png', cacheKey: ''),
        throwsArgumentError,
      );
      expect(
        () => MpImage(src: 'assets/logo.png', semanticLabel: ''),
        throwsArgumentError,
      );
      expect(
        () => MpImage(src: 'assets/logo.png', alt: ''),
        throwsArgumentError,
      );
      expect(
        () => MpImage(src: 'not base64!', source: MpImageSource.base64),
        throwsArgumentError,
      );

      final autoImage = MpImage(src: 'not base64!');
      expect(autoImage.props['source'], 'auto');
      expect(autoImage.props['src'], 'not base64!');
    });

    test('skeleton helpers reject invalid configuration', () {
      expect(() => MpSkeleton.box(), returnsNormally);
      expect(() => MpSkeleton.box(width: 0), throwsArgumentError);
      expect(() => MpSkeleton.box(height: -1), throwsArgumentError);
      expect(() => MpSkeleton.box(radius: -1), throwsArgumentError);
      expect(
        () => MpSkeleton.box(colorToken: 'bad-token'),
        throwsArgumentError,
      );
      expect(() => MpSkeleton.text(height: 0), throwsArgumentError);
      expect(() => MpSkeleton.text(radius: -1), throwsArgumentError);
      expect(() => MpSkeleton.circle(size: 0), throwsArgumentError);
      expect(() => MpSkeleton.card(height: 0), throwsArgumentError);
      expect(() => MpSkeleton.card(radius: -1), throwsArgumentError);
      expect(() => MpSkeleton.list(count: 0), throwsArgumentError);
      expect(() => MpSkeleton.list(itemHeight: 0), throwsArgumentError);
      expect(() => MpSkeleton.list(spacing: -1), throwsArgumentError);
    });

    test('lazy helpers reject invalid configuration', () {
      expect(
        () => MpLazy.section(id: '', child: MpText('Body')),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          cacheKey: '../products',
          targetState: 'products',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          cacheKey: 'products',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          cacheKey: 'products',
          targetState: 'Products',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          statusState: 'auth.token',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          bucket: 'session',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(id: 'products', child: MpText('Body'), retry: -1),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          retryDelay: const Duration(milliseconds: -1),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.section(
          id: 'products',
          child: MpText('Body'),
          ttl: Duration.zero,
        ),
        throwsArgumentError,
      );
      final loadActions = <MpAction>[
        MpBackend.loadMore(requestId: 'products', endpoint: 'products/page'),
      ];
      expect(
        () => MpLazy.chunk(
          id: '',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: loadActions,
          itemsState: 'products.items',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: const <MpAction>[],
          loadMoreActions: loadActions,
          itemsState: 'products.items',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: const <MpAction>[],
          itemsState: 'products.items',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: loadActions,
          itemsState: 'Products.items',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: loadActions,
          itemsState: 'products.items',
          cacheKeyPrefix: '../products',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: loadActions,
          itemsState: 'products.items',
          bucket: 'session',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: loadActions,
          itemsState: 'products.items',
          retry: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpLazy.chunk(
          id: 'products',
          itemTemplate: MpText('{{item.title}}'),
          initialActions: loadActions,
          loadMoreActions: loadActions,
          itemsState: 'products.items',
          ttl: Duration.zero,
        ),
        throwsArgumentError,
      );
      expect(() => MpLazy.loadMore(id: ''), throwsArgumentError);
    });

    test('repeat helpers reject invalid configuration', () {
      expect(
        () => MpRepeat(source: '', itemTemplate: MpText('Area')),
        throwsArgumentError,
      );
      expect(
        () => MpRepeat(source: 'state.items', itemTemplate: MpText('Area')),
        throwsArgumentError,
      );
      expect(
        () => MpRepeat(
          source: 'Areas: {{state.items}}',
          itemTemplate: MpText('Area'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpRepeat(
          source: '{{state.items}}',
          itemTemplate: MpText('Area'),
          spacing: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpRepeat(
          source: '{{state.items}}',
          itemTemplate: MpText('Area'),
          limit: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpRepeat(
          source: '{{state.items}}',
          itemTemplate: MpText('Area'),
          limit: 501,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpForEach(source: 'bad', itemTemplate: MpText('Area')),
        throwsArgumentError,
      );
    });

    test('search input helper rejects invalid configuration', () {
      expect(
        () => MpSearchInput(
          stateKey: 'Area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'auth.token',
          endpoint: '/areas/search',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '{{state.endpoint}}',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          method: 'PATCH',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          queryParam: 'bad-param',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          minLength: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          limit: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          debounce: const Duration(milliseconds: -1),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearchInput(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          cacheTtlSeconds: 0,
        ),
        throwsArgumentError,
      );
    });

    test('search namespace helpers reject invalid configuration', () {
      expect(
        () => MpSearch.clear(
          queryState: 'Area.query',
          targetState: 'area.results',
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            MpSearch.clear(queryState: 'area.query', targetState: 'auth.token'),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'Area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'auth.token',
          endpoint: '/areas/search',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          requestId: '',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '{{state.endpoint}}',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          method: 'PATCH',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          itemsPath: '{{state.path}}',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          limitParam: 'bad-param',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          limit: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          cacheTtlSeconds: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          body: <String, Object?>{'now': DateTime(2026)},
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'Area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'auth.token',
          endpoint: '/areas/search',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '{{state.endpoint}}',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          requestId: '',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          method: 'PATCH',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          cursorParam: 'bad-param',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          limit: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          cacheTtlSeconds: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.loadMore(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
          body: <String, Object?>{'now': DateTime(2026)},
        ),
        throwsArgumentError,
      );
      expect(
        () => MpSearch.input(
          stateKey: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
        ),
        returnsNormally,
      );
      expect(
        () => MpSearch.clear(
          queryState: 'area.query',
          targetState: 'area.results',
        ),
        returnsNormally,
      );
      expect(
        () => MpSearch.refresh(
          queryState: 'area.query',
          targetState: 'area.results',
          endpoint: '/areas/search',
        ),
        returnsNormally,
      );
    });

    test('core design widget helpers reject invalid configuration', () {
      expect(
        () => MpPadding(all: -1, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpContainer(width: -1, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpContainer(backgroundColor: '#FFF', child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(() => MpDivider(thickness: -1), throwsArgumentError);
      expect(() => MpDivider(color: '#FFF'), throwsArgumentError);
      expect(() => MpIcon(''), throwsArgumentError);
      expect(() => MpIcon('video'), throwsArgumentError);
      expect(() => MpListTile(title: ''), throwsArgumentError);
      expect(
        () => MpListTile(title: 'Profile', leadingIcon: 'video'),
        throwsArgumentError,
      );
      expect(() => MpChip(label: ''), throwsArgumentError);
      expect(() => MpChip(label: 'New', tone: 'brand'), throwsArgumentError);
      expect(() => MpBadge(label: ''), throwsArgumentError);
      expect(() => MpBadge(label: 'New', tone: 'brand'), throwsArgumentError);
    });

    test('future display and layout helpers reject invalid configuration', () {
      expect(() => MpAlert(title: '', tone: 'info'), throwsArgumentError);
      expect(() => MpAlert(title: 'Hi', tone: 'brand'), throwsArgumentError);
      expect(() => MpAlert(title: 'Hi', icon: 'video'), throwsArgumentError);
      expect(() => MpAvatar(), throwsArgumentError);
      expect(
        () => MpAvatar(initials: 'MH', icon: 'person'),
        throwsArgumentError,
      );
      expect(() => MpAvatar(icon: 'person', size: 0), throwsArgumentError);
      expect(
        () => MpGrid(children: const <MpNode>[], columns: 2),
        throwsArgumentError,
      );
      expect(
        () => MpGrid(children: <MpNode>[MpText('Hi')], columns: 7),
        throwsArgumentError,
      );
      expect(
        () => MpWrap(children: const <MpNode>[], spacing: 8),
        throwsArgumentError,
      );
      expect(() => MpProgress(value: -1), throwsArgumentError);
      expect(() => MpProgress(value: 2, max: 1), throwsArgumentError);
      expect(
        () => MpEmptyState(
          title: 'Empty',
          action: MpState.set('empty.retry', true),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpEmptyState(title: 'Empty', actionLabel: 'Retry'),
        throwsArgumentError,
      );
      expect(
        () => MpSection(title: '', child: MpText('Body')),
        throwsArgumentError,
      );
      expect(
        () => MpSection(
          title: 'Featured',
          child: MpText('Body'),
          actionLabel: 'View all',
        ),
        throwsArgumentError,
      );
    });

    test('safe layout primitives reject invalid configuration', () {
      expect(
        () => MpAlign(alignment: 'middle', child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(() => MpSpacer(flex: 0), throwsArgumentError);
      expect(() => MpListView(children: const <MpNode>[]), throwsArgumentError);
      expect(
        () => MpListView(children: <MpNode>[MpText('Hi')], spacing: -1),
        throwsArgumentError,
      );
      expect(
        () => MpListView(children: <MpNode>[MpText('Hi')], paddingLeft: -1),
        throwsArgumentError,
      );
    });

    test('visual layout primitives reject invalid configuration', () {
      expect(
        () => MpOpacity(opacity: -0.1, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpOpacity(opacity: 1.1, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpAspectRatio(aspectRatio: 0, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(() => MpStack(children: const <MpNode>[]), throwsArgumentError);
      expect(
        () => MpStack(alignment: 'middle', children: <MpNode>[MpText('Hi')]),
        throwsArgumentError,
      );
      expect(() => MpPositioned(child: MpText('Hi')), throwsArgumentError);
      expect(
        () => MpPositioned(top: -1, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpPositioned(left: 1, right: 1, width: 10, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpPositioned(top: 1, bottom: 1, height: 10, child: MpText('Hi')),
        throwsArgumentError,
      );
    });

    test('flex sizing primitives reject invalid configuration', () {
      expect(
        () => MpExpanded(flex: 0, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpFlexible(flex: -1, child: MpText('Hi')),
        throwsArgumentError,
      );
      expect(
        () => MpFlexible(fit: 'fill', child: MpText('Hi')),
        throwsArgumentError,
      );

      final expanded = MpExpanded(child: MpText('Hi'));
      final flexible = MpFlexible(child: MpText('Hi'));
      expect(expanded.props, <String, Object?>{'flex': 1});
      expect(flexible.props, <String, Object?>{'fit': 'loose', 'flex': 1});
    });

    test('runtime parity helpers reject invalid required fields', () {
      expect(
        () => MpBackendBuilder(requestId: '', endpoint: 'home/bootstrap'),
        throwsArgumentError,
      );
      expect(() => MpBackend.call(endpoint: ''), throwsArgumentError);
      expect(
        () => MpPagedBackendBuilder(
          requestId: 'coupons',
          endpoint: 'coupons/page',
          itemTemplate: MpText('{{item.title}}'),
          limit: 0,
        ),
        throwsArgumentError,
      );
      expect(() => MpNavigation.openScreen(''), throwsArgumentError);
    });

    test('state and router helpers reject invalid configuration', () {
      expect(
        () => MpStateBuilder(keys: const <String>[], child: MpText('Count')),
        throwsArgumentError,
      );
      expect(() => MpState.set('auth.token', 'secret'), throwsArgumentError);
      expect(() => MpState.increment('Count'), throwsArgumentError);
      expect(() => MpAction.sequence(const <MpAction>[]), throwsArgumentError);
      expect(() => MpRouter.push(''), throwsArgumentError);
    });

    test('cache helpers reject invalid configuration', () {
      expect(() => MpCache.state.set('../history', true), throwsArgumentError);
      expect(
        () => MpCache.set('history', true, bucket: 'session'),
        throwsArgumentError,
      );
      expect(
        () => MpCache.state.set('history', true, priority: 'hostPinned'),
        throwsArgumentError,
      );
      expect(
        () => MpCache.state.set('history', true, ttl: Duration.zero),
        throwsArgumentError,
      );
      expect(
        () => MpCache.state.get('history', targetState: 'auth.token'),
        throwsArgumentError,
      );
    });

    test('form helpers reject invalid configuration', () {
      const options = <MpOption>[
        MpOption(value: 'stem', label: 'STEM'),
        MpOption(value: 'arts', label: 'Arts'),
      ];

      expect(() => MpForm(children: const <MpNode>[]), throwsArgumentError);
      expect(
        () => MpTextInput(name: 'email', label: 'Email', minLength: -1),
        throwsArgumentError,
      );
      expect(
        () =>
            MpTextArea(name: 'essay', label: 'Essay', minLines: 6, maxLines: 4),
        throwsArgumentError,
      );
      expect(
        () => MpDropdown(
          name: 'program',
          label: 'Program',
          options: const <MpOption>[],
        ),
        throwsArgumentError,
      );
      expect(
        () => MpRadioGroup(
          name: 'level',
          label: 'Level',
          options: options,
          initialValue: 'missing',
        ),
        throwsArgumentError,
      );
      expect(
        () => MpDropdown(
          name: 'program',
          label: 'Program',
          options: const <MpOption>[
            MpOption(value: 'stem', label: 'STEM'),
            MpOption(value: 'stem', label: 'Duplicate'),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () => MpFormSubmit(label: 'Submit', endpoint: ''),
        throwsArgumentError,
      );
      expect(
        () => MpAction.toast(message: 'Saved', durationMs: 0),
        throwsArgumentError,
      );
      expect(() => MpDialog.show(message: ''), throwsArgumentError);
    });
  });
}
