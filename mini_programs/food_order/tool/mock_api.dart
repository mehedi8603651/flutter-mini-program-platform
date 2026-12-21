import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, dynamic>;

String money(int minor) =>
    '৳${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

final menu = {
  for (final (id, name, bn, description, price, category) in [
    (
      'biryani',
      'Chicken biryani',
      'চিকেন বিরিয়ানি',
      'Fragrant rice, spiced chicken and cucumber salad.',
      26000,
      'meals',
    ),
    (
      'tehari',
      'Beef tehari',
      'বিফ তেহারি',
      'Slow-cooked beef with mustard oil and green chilli.',
      29000,
      'meals',
    ),
    (
      'lassi',
      'Mango lassi',
      'আমের লাচ্ছি',
      'Chilled yoghurt blended with ripe mango.',
      8500,
      'drinks',
    ),
    (
      'khichuri',
      'Vegetable khichuri',
      'সবজি খিচুড়ি',
      'Rice and lentils with seasonal vegetables.',
      15000,
      'meals',
    ),
    (
      'tea',
      'Milk tea',
      'দুধ চা',
      'Black tea with milk and cardamom.',
      3050,
      'drinks',
    ),
    (
      'lime',
      'Fresh lime',
      'লেবুর শরবত',
      'Lime, mint and a pinch of salt.',
      6500,
      'drinks',
    ),
  ])
    id: {
      'id': id,
      'name': name,
      'bn': bn,
      'description': description,
      'priceMinor': price,
      'price': money(price),
      'category': category,
    },
};

class FoodShop {
  FoodShop(this.failFirstOrder);
  bool failFirstOrder;
  final quantities = <String, int>{};
  final orders = <String, Json>{};
  String? draft;
  String profileName = 'Demo shopper';
  int revision = 0;

  Json page(Map<String, String> params) {
    final query = (params['q'] ?? '').trim().toLowerCase();
    final offset = int.parse(params['cursor'] ?? '0');
    final limit = int.parse(params['limit'] ?? '20');
    if (offset < 0 || limit < 1 || limit > 100) throw const FormatException();
    final all = menu.values
        .where(
          (item) =>
              (params['category'] == null ||
                  params['category'] == item['category']) &&
              '${item['name']} ${item['bn']}'.toLowerCase().contains(query),
        )
        .toList();
    final items = all.skip(offset).take(limit).toList();
    final more = offset + items.length < all.length;
    return {
      'items': items,
      'hasMore': more,
      if (more) 'nextCursor': '${offset + items.length}',
      'active': query.isNotEmpty,
    };
  }

  Json cart() {
    var count = 0;
    var total = 0;
    final items = <Json>[];
    quantities.forEach((id, quantity) {
      final item = menu[id]!;
      final line = (item['priceMinor'] as int) * quantity;
      count += quantity;
      total += line;
      items.add({
        ...item,
        'quantity': quantity,
        'lineMinor': line,
        'line': money(line),
      });
    });
    return {
      'items': items,
      'count': count,
      'hasItems': items.isNotEmpty,
      'totalMinor': total,
      'total': money(total),
      'hasOrder': orders.isNotEmpty,
    };
  }

  Json demoSession() => {
    'authenticated': true,
    'user': {'uid': 'test-shopper', 'email': 'shopper@example.test'},
    'idToken': 'demo-session',
    'refreshToken': 'demo-refresh',
    'expiresIn': 3600,
  };
  Json handle(String method, Uri uri, Json body) {
    switch ((method, uri.path)) {
      case ('POST', '/auth/email/sign-in'):
        if (body['email'] != 'shopper@example.test' ||
            body['password'] != 'demo1234')
          throw HttpStatus.unauthorized;
        return demoSession();
      case ('POST', '/auth/refresh'):
        if (body['refreshToken'] != 'demo-refresh')
          throw HttpStatus.unauthorized;
        return demoSession();
      case ('POST', '/auth/sign-out'):
        return {'ok': true};
      case ('GET', '/profile'):
        return {'name': profileName};
      case ('POST', '/profile'):
        final name = body['name'];
        if (name is! String || name.trim().isEmpty || name.length > 40)
          throw HttpStatus.badRequest;
        profileName = name.trim();
        return {'name': profileName};
      case ('POST', '/delivery'):
        final address = body['address'];
        if (address is! String ||
            address.trim().isEmpty ||
            address.length > 120)
          throw HttpStatus.badRequest;
        return {'valid': true};
      case ('POST', '/product'):
        return menu[body['id']] ?? (throw HttpStatus.notFound);
      case ('GET', '/orders'):
        return {'items': orders.values.toList().reversed.toList()};
      case ('POST', '/order'):
        return orders.values.firstWhere(
          (o) => o['orderId'].toString() == body['id'].toString(),
          orElse: () => throw HttpStatus.notFound,
        );
      case ('GET', '/health'):
        return {'ok': true};
      case ('GET', '/menu') || ('GET', '/menu/search'):
        return page(uri.queryParameters);
      case ('GET', '/cart'):
        return cart();
      case ('POST', '/cart'):
        final id = body['id'];
        if (id is! String || !menu.containsKey(id))
          throw const FormatException();
        final qty = quantities[id] ?? 0;
        final next = switch (body['op']) {
          'add' when qty < 20 => qty + 1,
          'subtract' when qty > 0 => qty - 1,
          'remove' when qty > 0 => 0,
          _ => throw const FormatException(),
        };
        if (next == 0) {
          quantities.remove(id);
        } else {
          quantities[id] = next;
        }
        revision++;
        draft = null;
        return cart();
      case ('POST', '/orders/draft'):
        if (quantities.isEmpty) throw HttpStatus.conflict;
        draft = 'draft-$revision';
        return {...cart(), 'draftId': draft};
      case ('POST', '/orders'):
        final key = body['draftId'];
        if (key is! String) throw const FormatException();
        if (orders.containsKey(key)) return orders[key]!;
        if (key != draft || quantities.isEmpty) throw HttpStatus.conflict;
        final receipt = {
          ...cart(),
          'orderId': orders.length + 1,
          'status': 'Confirmed',
        };
        orders[key] = receipt;
        draft = null;
        quantities.clear();
        if (failFirstOrder) {
          failFirstOrder = false;
          throw HttpStatus.serviceUnavailable;
        }
        return receipt;
      case ('GET', _) when uri.path.startsWith('/orders/'):
        final id = uri.path.substring('/orders/'.length);
        if (id == 'latest' && orders.isNotEmpty) return orders.values.last;
        return orders.values.firstWhere(
          (order) => order['orderId'].toString() == id,
          orElse: () => throw HttpStatus.notFound,
        );
      default:
        throw HttpStatus.notFound;
    }
  }
}

Future<HttpServer> serve({int port = 9090, bool failFirstOrder = false}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final shop = FoodShop(failFirstOrder);
  server.listen((req) async {
    final response = req.response;
    response.headers.contentType = ContentType.json;
    try {
      final bytes = <int>[];
      await for (final chunk in req) {
        if (bytes.length + chunk.length > 4096)
          throw HttpStatus.requestEntityTooLarge;
        bytes.addAll(chunk);
      }
      final body = bytes.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(utf8.decode(bytes));
      if (body is! Json) throw const FormatException();
      if (req.method == 'POST' &&
          const {
            '/orders/draft',
            '/orders',
            '/profile',
            '/delivery',
          }.contains(req.uri.path) &&
          req.headers.value('authorization') != 'Bearer demo-session')
        throw HttpStatus.unauthorized;
      response.write(jsonEncode(shop.handle(req.method, req.uri, body)));
    } on FormatException {
      response.statusCode = 400;
      response.write('{"message":"Invalid request"}');
    } on int catch (status) {
      response.statusCode = status;
      response.write('{"message":"Request could not be confirmed"}');
    } on IOException {
      return;
    } finally {
      stdout.writeln(
        '${req.method} ${req.uri.path} ${response.statusCode} orders=${shop.orders.length}',
      );
      await response.close();
    }
  });
  return server;
}

Future<void> main(List<String> args) async {
  final server = await serve(
    failFirstOrder: args.contains('--fail-first-order'),
  );
  stdout.writeln('Food Order demo on http://127.0.0.1:${server.port}');
}
