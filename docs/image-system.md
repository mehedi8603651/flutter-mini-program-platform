# Images in mini-program screens

Use the matching contracts, UI and SDK revisions together. Older strict renderers can reject new image properties. Existing images without these options keep their default JSON shape.

## Authoring

```dart
Mp.image(
  src: 'https://cdn.example.org/menu/rice.webp',
  thumbnailSrc: 'https://cdn.example.org/menu/rice-small.webp',
  width: 280,
  medium: const MpImageSize(width: 420),
  expanded: const MpImageSize(width: 640),
  aspectRatio: 16 / 9,
  fit: MpImageFit.cover,
  borderRadius: 12,
  semanticLabel: 'Vegetable rice',
  error: Mp.text('Photo unavailable'),
)
```

The available container width selects the page breakpoint. Each larger size inherits omitted dimensions. Set one dimension and a ratio to reserve space before loading. Explicit width and height together take precedence, subject to parent constraints. Dimensions are limited to 10,000 logical pixels and ratios to 0.01 through 100.

Supply a small public thumbnail separately. The renderer requests it while the main image is pending, applies the same network policy and sends no author headers on the thumbnail request. A missing or denied preview uses the placeholder. The main image owns accessibility and error handling. Temporary host media uses an opaque reference and cannot specify a remote thumbnail.

## Host policy

Pass an instance like this to the `imagePolicy` argument of `MiniProgramConfig` or `MiniProgramHost`.

```dart
final policy = MiniProgramImagePolicy(
  allowedDomains: {'cdn.example.org'},
  allowedHeaders: {'accept'},
  maxDownloadBytes: 2 * 1024 * 1024,
  maxDecodePixels: 2 * 1024 * 1024,
);
```

- Configure explicit trusted domains for untrusted publishers. Omitted domains allow HTTPS hosts by default. An empty set blocks network images. Matching uses exact hostnames and covers all ports on that host. Subdomains require separate entries. This is a hostname check, with no DNS or IP range filtering.
- Local preview addresses localhost, 127.0.0.1, ::1 and 10.0.2.2 require host opt-in via `allowLocalPreview` and must still pass the domain policy. Only these preview addresses may use HTTP. Resolved bindings are checked before requests. Redirects are rejected. Web servers must permit browser CORS access.
- Static headers are limited to Accept, Accept-Language and X-Image, with printable ASCII values up to 256 characters. The host can narrow that list. Keep credentials out of public documents and URLs.
- Each download has a 15-second deadline and a default 5 MiB ceiling, checked against declared and streamed bytes. Inline base64 has a separate 1 MiB decoded byte limit. Source images above 64 million pixels or 32,768 pixels on either axis are rejected at decode sizing. Requested output uses display constraints and pixel density, capped by default at 4,194,304 pixels per frame. Actual memory use depends on the platform codec and animation.
- Flutter memory reuse requires host permission, an eligible manifest cache policy and widget caching. Set `cache: false` per image or `allowCache: false` on the policy. Cache identity includes app, version, policy instance, source, headers and decode settings. A custom cache key cannot override these boundaries. Temporary media bypasses reuse. Private, no-store, no-cache and max-age=0 responses are evicted. Browser HTTP caches and persistent artifact storage have separate policies.
