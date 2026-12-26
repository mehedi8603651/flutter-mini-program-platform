part of '../../http_mini_program_source.dart';

extension _HttpMiniProgramSourceTransport on HttpMiniProgramSource {
  Future<List<int>> _loadSingleBytes(
    Uri uri, {
    required String resourceLabel,
    required List<Uri> attemptedUris,
    bool conditional = false,
  }) async {
    late final http.Response response;
    final previous = conditional ? _validators[uri] : null;
    try {
      final limit = switch (resourceLabel) {
        'screen' => maxScreenBytes,
        'JSON data asset' => maxDataBytes,
        _ => maxMetadataBytes,
      };
      if (_disposed) throw StateError('Source disposed.');
      final abort = Completer<void>();
      _pending.add(abort);
      try {
        response = await _readResponse(uri, limit, abort, previous?.$1).timeout(
          requestTimeout,
          onTimeout: () {
            if (!abort.isCompleted) abort.complete();
            throw TimeoutException(resourceLabel);
          },
        );
      } finally {
        _pending.remove(abort);
      }
    } on MiniProgramSourceException {
      rethrow;
    } on TimeoutException {
      throw _TransportSourceException(
        MiniProgramSourceException(
          message:
              'Timed out while loading $resourceLabel from the mini-program backend.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
          details: <String, dynamic>{
            'uri': uri.toString(),
            'resourceLabel': resourceLabel,
            'requestTimeoutMs': requestTimeout.inMilliseconds,
            'transportError': 'timeout',
            if (attemptedUris.length > 1)
              'attemptedUris': attemptedUris
                  .map((candidateUri) => candidateUri.toString())
                  .toList(),
          },
        ),
      );
    } catch (error) {
      throw _TransportSourceException(
        MiniProgramSourceException(
          message:
              'Failed to reach the mini-program backend while loading $resourceLabel.',
          errorCode: MiniProgramErrorCodes.backendUnreachable,
          details: <String, dynamic>{
            'uri': uri.toString(),
            'resourceLabel': resourceLabel,
            'transportError': error.toString(),
            if (attemptedUris.length > 1)
              'attemptedUris': attemptedUris
                  .map((candidateUri) => candidateUri.toString())
                  .toList(),
          },
        ),
      );
    }

    if (response.statusCode == 304 && previous != null) {
      return previous.$2;
    }
    if (conditional) {
      _validators.remove(uri);
      final tag = response.headers['etag'];
      if (response.statusCode == 200 &&
          tag != null &&
          !(response.headers['cache-control'] ?? '').toLowerCase().contains(
            'no-store',
          ) &&
          response.headers['vary'] != '*') {
        var allowed = resourceLabel == 'screen';
        if (resourceLabel == 'manifest') {
          try {
            final manifest = MiniProgramManifest.fromJson(
              jsonDecode(utf8.decode(response.bodyBytes))
                  as Map<String, dynamic>,
            );
            allowed = manifest.allowsManifestStaleCache;
          } catch (_) {
            /* Normal decoding reports malformed documents. */
          }
        }
        if (allowed) {
          _remember(uri, tag, response.bodyBytes);
        }
      }
    }
    if (response.statusCode != 200) {
      throw _buildSourceException(
        uri: uri,
        resourceLabel: resourceLabel,
        response: response,
      );
    }

    return response.bodyBytes;
  }

  Future<http.Response> _readResponse(
    Uri uri,
    int limit,
    Completer<void> abort,
    String? validator,
  ) async {
    final request = http.AbortableRequest(
      'GET',
      uri,
      abortTrigger: abort.future,
    )..headers.addAll(_requestHeaders());
    if (validator != null) {
      request.headers['If-None-Match'] = validator;
    }
    final response = await _client.send(request);
    final buffer = BytesBuilder(copy: false);
    Never tooLarge() {
      if (!abort.isCompleted) abort.complete();
      throw MiniProgramSourceException(
        message: 'Delivery response exceeds $limit bytes.',
        errorCode: 'delivery_payload_too_large',
        statusCode: response.statusCode,
        details: {'maxBytes': limit},
      );
    }

    if ((response.contentLength ?? 0) > limit || abort.isCompleted) {
      await response.stream.listen(null).cancel();
      if (abort.isCompleted) throw StateError('Request cancelled.');
      tooLarge();
    }
    await for (final chunk in response.stream) {
      if (abort.isCompleted) throw StateError('Request cancelled.');
      if (chunk.length > limit - buffer.length) tooLarge();
      buffer.add(chunk);
    }
    return http.Response.bytes(
      buffer.takeBytes(),
      response.statusCode,
      headers: response.headers,
    );
  }

  Map<String, String> _requestHeaders() {
    return <String, String>{...headers};
  }
}
