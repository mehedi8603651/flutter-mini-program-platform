import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../../cart/application/cart.dart';

MpNode buildFoodOrderHome() => menuPage('menu', 'Food Order');

MpNode menuPage(String key, String title) {
  final home = key == 'menu';
  final endpoint = home || key == 'search' ? 'menu' : 'menu?category=$key';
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
    if (home)
      Mp.card(
        backgroundColor: '#EAF4EA',
        child: Mp.richText(
          spans: const [
            MpTextSpan(
              text: 'আজকের মেনু  ',
              style: MpTextStyle(weight: MpFontWeight.bold, color: '#164535'),
            ),
            MpTextSpan(text: 'Fresh from our kitchen'),
          ],
        ),
      ),
    request(
      'cart',
      'cart',
      stack([
        cartLink(),
        Mp.condition(
          condition: cartRepository.resource.field<bool>('hasOrder').bind(),
          whenTrue: track(),
        ),
      ]),
    ),
    if (home || key == 'search') ...[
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
          Mp.chip(label: 'Meals', action: Mp.router.pushNamed('meals')),
          Mp.chip(label: 'Drinks', action: Mp.router.pushNamed('drinks')),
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
  ], back: !home && key != 'search');
}

MpNode searchPage() => menuPage('search', 'Find food');
MpNode _meal() => const MealCard().build();

class MealCard extends MpComponent {
  const MealCard();
  @override
  MpNode build() => Mp.card(
    paddingAll: 14,
    child: stack([
      Mp.heading('{{item.name}}', size: 20),
      Mp.text('{{item.bn}}', size: 17),
      Mp.text('{{item.price}}', weight: 'bold', color: '#176145'),
      button(
        'Details',
        Mp.router.pushNamed('details', pathParameters: {'id': '{{item.id}}'}),
        light: true,
      ),
    ]),
  );
}

MpNode details() => page('Dish details', [
  request(
    'product',
    'product',
    stack([
      Mp.heading('{{backend.product.data.name}}'),
      Mp.text('{{backend.product.data.bn}}', size: 18),
      Mp.text('{{backend.product.data.description}}'),
      Mp.heading('{{backend.product.data.price}}', size: 22),
    ]),
    method: 'POST',
    body: {'id': '{{route.path.id}}'},
  ),
  request(
    'cart',
    'cart',
    stack([button('Add to cart', addItem('{{route.path.id}}')), cartLink()]),
  ),
]);
