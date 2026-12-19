import 'package:mini_program_ui/mini_program_ui.dart';
import 'shared.dart';

MpNode buildFoodOrderHome() => menuPage('menu', 'Food Order');

MpNode menuPage(String key, String title) {
  final home = key == 'menu';
  final endpoint = home ? 'menu' : 'menu?category=$key';
  final more = Mp.backend.loadMore(
    requestId: key,
    endpoint: endpoint,
    limit: 2,
  );
  final list = Mp.pagedBackendBuilder(
    requestId: key,
    endpoint: endpoint,
    limit: 2,
    itemKeyPath: 'id',
    itemTemplate: _meal(),
    loading: Mp.text('Loading menu…'),
    error: retry(more),
    loadingMore: Mp.text('Loading more…'),
    loadMore: button('Load more', more, light: true),
    empty: Mp.text('No dishes available.'),
  );
  return page(title, [
    request(
      'cart',
      'cart',
      stack([
        cartLink(),
        Mp.condition(
          condition: '{{backend.cart.data.hasOrder}}',
          whenTrue: track(),
        ),
      ]),
    ),
    if (home) ...[
      Mp.searchInput(
        stateKey: 'query',
        targetState: 'matches',
        endpoint: 'menu/search',
        label: 'Search menu',
        hint: 'Tea বা চা',
        minLength: 1,
      ),
      Mp.wrap(
        children: [
          Mp.chip(label: 'Meals', action: Mp.router.push('meals')),
          Mp.chip(label: 'Drinks', action: Mp.router.push('drinks')),
        ],
      ),
      Mp.stateBuilder(
        keys: ['matches'],
        child: Mp.condition(
          condition: '{{state.matches.active}}',
          whenTrue: Mp.repeat(
            source: '{{state.matches.items}}',
            itemKeyPath: 'id',
            itemTemplate: _meal(),
            empty: Mp.text('No matches. Try another dish.'),
          ),
          whenFalse: list,
        ),
      ),
    ] else
      list,
  ], back: !home);
}

MpNode _meal() => Mp.card(
  paddingAll: 14,
  child: stack([
    Mp.heading('{{item.name}}', size: 20),
    Mp.text('{{item.bn}}', size: 17),
    Mp.text('{{item.price}}', weight: 'bold', color: '#176145'),
    button(
      'Details',
      Mp.router.push(
        'details',
        params: {
          for (final key in ['id', 'name', 'bn', 'description', 'price'])
            key: '{{item.$key}}',
        },
      ),
      light: true,
    ),
  ]),
);

MpNode details() => page('{{route.name}}', [
  Mp.text('{{route.bn}}', size: 18),
  Mp.text('{{route.description}}'),
  Mp.heading('{{route.price}}', size: 22),
  request(
    'cart',
    'cart',
    stack([button('Add to cart', change('{{route.id}}', 'add')), cartLink()]),
  ),
]);
