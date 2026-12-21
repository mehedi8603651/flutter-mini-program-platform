import 'dart:convert';
import 'dart:io';
import 'package:test/test.dart';

import '../tool/mock_api.dart';

void main() {
  late HttpServer server;
  final client = HttpClient();
  setUp(() async => server = await serve(port: 0, failFirstOrder: true));
  tearDown(() => server.close(force: true));
  tearDownAll(() => client.close(force: true));

  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? post,
    int status = 200,
    bool authorized = true,
  }) async {
    final req = await client.open(
      post == null ? 'GET' : 'POST',
      '127.0.0.1',
      server.port,
      '/$path',
    );
    if (authorized) req.headers.set('authorization', 'Bearer demo-session');
    if (post != null) req.write(jsonEncode(post));
    final response = await req.close();
    final body = await utf8.decoder.bind(response).join();
    expect(response.statusCode, status, reason: body);
    return jsonDecode(body) as Map<String, dynamic>;
  }

  test('demo session, profile, protected writes and product lookup', () async {
    await request('orders/draft', post: {}, authorized: false, status: 401);
    await request('auth/email/sign-in', post: {}, status: 401);
    expect(
      (await request(
        'auth/email/sign-in',
        post: {'email': 'shopper@example.test', 'password': 'demo1234'},
      ))['authenticated'],
      true,
    );
    await request('profile', post: {'name': 'Asha'});
    expect((await request('profile'))['name'], 'Asha');
    await request('delivery', post: {'address': ''}, status: 400);
    expect(
      (await request('product', post: {'id': 'biryani'}))['name'],
      'Chicken biryani',
    );
  });
  test('pages, category, Bengali search and empty results', () async {
    final page = await request('menu?limit=2');
    final next = await request('menu?limit=2&cursor=${page["nextCursor"]}');
    expect(page['items'], hasLength(2));
    expect(next['items'].first['id'], isNot(page['items'].first['id']));
    expect(
      (await request('menu?category=drinks'))['items'].first['category'],
      'drinks',
    );
    expect(
      (await request(
        'menu/search?q=${Uri.encodeQueryComponent("বিরিয়ানি")}',
      ))['items'].first['id'],
      'biryani',
    );
    expect((await request('menu/search?q=xyz'))['items'], isEmpty);
    await request('menu?cursor=-1', status: 400);
  });

  test('server prices, quantities, removals and stale drafts', () async {
    await request('orders/draft', post: {}, status: 409);
    await request('cart', post: {'id': 'unknown', 'op': 'add'}, status: 400);
    final add = {'id': 'biryani', 'op': 'add', 'price': 1};
    await request('cart', post: add);
    await request('cart', post: add);
    expect((await request('cart'))['totalMinor'], 52000);
    final draft = await request('orders/draft', post: {});
    await request('cart', post: {'id': 'biryani', 'op': 'subtract'});
    await request('orders', post: {'draftId': draft['draftId']}, status: 409);
    expect((await request('cart'))['count'], 1);
    expect(
      (await request('cart', post: {'id': 'biryani', 'op': 'remove'}))['count'],
      0,
    );
  });

  test('lost confirmation and repeated submissions create one order', () async {
    await request('cart', post: {'id': 'biryani', 'op': 'add'});
    final draft = await request('orders/draft', post: {});
    expect(await request('orders/draft', post: {}), draft);
    final body = {'draftId': draft['draftId'], 'totalMinor': 0};
    await request('orders', post: body, status: 503);
    final results = await Future.wait([
      request('orders', post: body),
      request('orders', post: body),
    ]);
    expect(results.first, results.last);
    expect(results.first['totalMinor'], 26000);
    expect((await request('orders/1'))['orderId'], 1);
    await request('orders/2', status: 404);
    expect((await request('cart'))['count'], 0);
  });
}
