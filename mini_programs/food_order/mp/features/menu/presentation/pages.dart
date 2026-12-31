import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../../cart/application/cart.dart';

MpNode buildFoodOrderHome() => menuPage('menu', 'Food Order');

MpNode menuPage(String key, String title) {
  final home = key == 'menu';
  final endpoint = home || key == 'search' ? 'menu' : 'menu?category=$key';
  final more = MpBackend.loadMore(requestId: key, endpoint: endpoint, limit: 2);
  final list = MpPagedBackendBuilder(
    requestId: key,
    endpoint: endpoint,
    limit: 2,
    itemKeyPath: 'id',
    itemTemplate: _meal(),
    loading: MpText('Loading menu…'),
    error: retry(more),
    loadingMore: MpText('Loading more…'),
    loadMore: button('Load more', more, light: true),
    empty: MpText('No dishes available.'),
  );
  return page(title, [
    if (home)
      MpCard(
        backgroundColor: '#EAF4EA',
        child: MpRichText(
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
        MpCondition(
          condition: cartRepository.resource.field<bool>('hasOrder').bind(),
          whenTrue: track(),
        ),
      ]),
    ),
    if (home || key == 'search') ...[
      MpSearchInput(
        stateKey: 'query',
        targetState: 'matches',
        endpoint: 'menu/search',
        label: 'Search menu',
        hint: 'Tea বা চা',
        minLength: 1,
      ),
      MpWrap(
        children: [
          MpChip(label: 'Meals', action: MpRouter.pushNamed('meals')),
          MpChip(label: 'Drinks', action: MpRouter.pushNamed('drinks')),
        ],
      ),
      MpStateBuilder(
        keys: ['matches'],
        child: MpCondition(
          condition: '{{state.matches.active}}',
          whenTrue: MpRepeat(
            source: '{{state.matches.items}}',
            itemKeyPath: 'id',
            itemTemplate: _meal(),
            empty: MpText('No matches. Try another dish.'),
          ),
          whenFalse: list,
        ),
      ),
    ] else
      list,
  ], back: !home && key != 'search');
}

MpNode searchPage() => menuPage('search', 'Find food');
MpNode _meal() => const MealCard().toNode();

class MealCard extends MpStatelessWidget {
  const MealCard();
  @override
  MpWidget build(MpContext context) => MpCard(
    paddingAll: 14,
    child: stack([
      MpHeading('{{item.name}}', fontSize: 20),
      MpText('{{item.bn}}', fontSize: 17),
      MpText('{{item.price}}', weight: MpFontWeight.bold, color: '#176145'),
      button(
        'Details',
        MpRouter.pushNamed('details', pathParameters: {'id': '{{item.id}}'}),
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
      MpHeading('{{backend.product.data.name}}'),
      MpText('{{backend.product.data.bn}}', fontSize: 18),
      MpText('{{backend.product.data.description}}'),
      MpHeading('{{backend.product.data.price}}', fontSize: 22),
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
