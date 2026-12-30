part of '../../mini_program_data_resource.dart';

Future<Map<String, dynamic>?> _searchDataResource(
  MiniProgramDataResourceManager manager, {
  required String appId,
  required String version,
  required String resourceId,
  required String query,
  required List<String> fields,
  required String? itemsPath,
  required int minQueryLength,
  required int limit,
  required String targetState,
}) async {
  final trimmedQuery = query.trim();
  if (query.length > 256) {
    throw const MiniProgramDataException(
      code: MiniProgramErrorCodes.dataInvalidQuery,
      message: 'Data search query cannot exceed 256 characters.',
    );
  }
  final searchKey = '$appId\u0000$resourceId\u0000$targetState';
  final generation = (manager._searchGenerations[searchKey] ?? 0) + 1;
  manager._searchGenerations[searchKey] = generation;
  await Future<void>.delayed(Duration.zero);
  if (manager._searchGenerations[searchKey] != generation) {
    return null;
  }
  if (trimmedQuery.isEmpty || trimmedQuery.length < minQueryLength) {
    return <String, dynamic>{
      'query': trimmedQuery,
      'items': <Object?>[],
      'matchCount': 0,
      'truncated': false,
    };
  }

  final resourceKey = _resourceKey(appId, version, resourceId);
  final resource = manager._resources[resourceKey];
  if (resource == null) {
    throw MiniProgramDataException(
      code: MiniProgramErrorCodes.dataResourceNotFound,
      message: 'Data resource "$resourceId" has not been loaded.',
      details: <String, dynamic>{'resourceId': resourceId},
    );
  }
  final indexKey =
      '$resourceKey\u0000${itemsPath ?? ''}\u0000${fields.join('|')}';
  final existing = manager._indexes[indexKey];
  final items = itemsPath == null
      ? resource.value
      : _readDataPath(resource.value, itemsPath);
  final input = (
    existing,
    existing == null ? items : null,
    fields,
    trimmedQuery,
    limit,
  );
  final response = items is List && items.length >= 1000
      ? await runDataWork(_indexedSearch, input, 'mp.search')
      : _indexedSearch(input);
  if (manager._searchGenerations[searchKey] != generation ||
      !identical(resource, manager._resources[resourceKey])) {
    return null;
  }
  manager._indexes[indexKey] = existing ?? response.$1;
  _trimDataSearchIndexes(manager);
  return response.$2;
}

(_DataSearchIndex, Map<String, dynamic>) _indexedSearch(
  (_DataSearchIndex?, Object?, List<String>, String, int) input,
) {
  final (cached, items, fields, query, limit) = input;
  final index =
      cached ?? _buildDataSearchIndex(items, fields: fields, itemsPath: null);
  return (index, _rankMatches(index, query, limit));
}

Map<String, dynamic> _rankMatches(
  _DataSearchIndex index,
  String trimmedQuery,
  int limit,
) {
  final normalizedQuery = _normalizeSearchText(trimmedQuery);
  final queryTokens = normalizedQuery
      .split(' ')
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
  final matches = <_RankedDataItem>[];
  for (final record in index.records) {
    final rank = record.rank(normalizedQuery, queryTokens);
    if (rank != null) {
      matches.add(_RankedDataItem(rank: rank, record: record));
    }
  }
  matches.sort((left, right) {
    final rankOrder = left.rank.compareTo(right.rank);
    return rankOrder != 0
        ? rankOrder
        : left.record.sourceIndex.compareTo(right.record.sourceIndex);
  });

  final selected = matches.take(limit).map((match) => match.record.item);
  return <String, dynamic>{
    'query': trimmedQuery,
    'items': selected.toList(growable: false),
    'matchCount': matches.length,
    'truncated': matches.length > limit,
  };
}
