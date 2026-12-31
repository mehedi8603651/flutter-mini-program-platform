import 'dart:convert';

import 'package:http/http.dart' as http;

const site = 'https://mehedi8603651.github.io/flutter-mini-program-platform/';

class Listing {
  const Listing(
    this.id,
    this.title,
    this.version,
    this.summary, {
    this.bundle = false,
  });
  final bool bundle;
  final String id, title, version, summary;
}

List<Listing> parseCatalog(String text) {
  final json = jsonDecode(text);
  if (json is! Map ||
      json['apps'] is! List ||
      (json['apps'] as List).length > 48 ||
      (json['apps'] as List).isEmpty) {
    throw const FormatException('Invalid catalog');
  }
  final ids = <String>{};
  final result = <Listing>[];
  for (final row in json['apps'] as List) {
    if (row is! Map) throw const FormatException('Invalid listing');
    final id = row['id'],
        title = row['title'],
        version = row['version'],
        summary = row['summary'] ?? '';
    if (id is! String ||
        !RegExp(r'^[a-z][a-z0-9_]{0,47}$').hasMatch(id) ||
        !ids.add(id) ||
        version is! String ||
        !RegExp(r'^\d{1,6}\.\d{1,6}\.\d{1,6}$').hasMatch(version) ||
        title is! String ||
        title.trim().isEmpty ||
        title.length > 60 ||
        summary is! String ||
        summary.length > 120) {
      throw const FormatException('Invalid listing');
    }
    result.add(
      Listing(id, title, version, summary, bundle: row['bundle'] == true),
    );
  }
  return result;
}

Future<String> fetchCatalog() => fetchPublicJson(
  Uri.parse('${site}catalog.json?t=${DateTime.now().millisecondsSinceEpoch}'),
  65536,
);

/// One speculative transfer for the most likely first selection.
class StorePack {
  StorePack(this.item);
  final Listing item;
  final _client = http.Client();
  late final Future<String?> result = _fetch();

  Future<String?> _fetch() async {
    try {
      return await fetchPublicJson(
        Uri.parse('${site}bundles/${item.id}/${item.version}.json'),
        512 * 1024,
        transport: _client,
      );
    } on Exception {
      return null;
    }
  }

  void close() => _client.close();
}

Future<String> fetchPublicJson(
  Uri uri,
  int limit, {
  http.Client? transport,
}) async {
  final client = transport ?? http.Client();
  try {
    return await (() async {
      final request = http.Request('GET', uri)..followRedirects = false;
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw const FormatException('Store unavailable');
      }
      final bytes = <int>[];
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > limit) {
          throw const FormatException('Response too large');
        }
        bytes.addAll(chunk);
      }
      return utf8.decode(bytes);
    })().timeout(const Duration(seconds: 12));
  } finally {
    client.close();
  }
}
