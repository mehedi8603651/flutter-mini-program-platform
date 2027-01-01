part of '../../mp_screen_renderer.dart';

class _MpImage extends StatelessWidget {
  const _MpImage({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final breakpoints = _MpResponsiveScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final available = box.hasBoundedWidth
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        final dims = <String, dynamic>{
          ...node.props,
          if (available >= breakpoints.mediumMinWidth)
            ...?node.props['medium'] as Map?,
          if (available >= breakpoints.expandedMinWidth)
            ...?node.props['expanded'] as Map?,
        };
        final width = (dims['width'] as num?)?.toDouble();
        final height = (dims['height'] as num?)?.toDouble();
        final ratio = _optionalDouble(node, 'aspectRatio');
        Widget image = LayoutBuilder(builder: _buildImage);
        final radius = _optionalDouble(node, 'borderRadius');
        if (radius != null) {
          image = ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: image,
          );
        }
        final opacity = _double(node, 'opacity', fallback: 1);
        if (opacity < 1) image = Opacity(opacity: opacity, child: image);
        if (ratio != null) {
          if (width == null &&
              height == null &&
              !box.hasBoundedWidth &&
              !box.hasBoundedHeight) {
            image = SizedBox(
              width: available,
              child: AspectRatio(aspectRatio: ratio, child: image),
            );
          } else {
            image = AspectRatio(aspectRatio: ratio, child: image);
          }
        }
        return SizedBox(width: width, height: height, child: image);
      },
    );
  }

  Widget _buildImage(BuildContext context, BoxConstraints box) {
    final scope = MiniProgramSdkScope.maybeOf(context);
    if (scope != null && !scope.isForeground) return const SizedBox.shrink();
    var src = bindings.resolveString(node.props['src'] as String);
    final configured = _string(node, 'source');
    var source = configured == 'auto' ? MpImageRules.infer(src) : configured;
    if (node.props.containsKey('variants')) {
      final resolver = scope?.mediaAssetSource;
      final version = scope?.miniProgramVersion;
      if (scope == null || resolver == null || version == null) {
        return _imageErrorFallback(context);
      }
      try {
        final asset = resolver.resolveMediaAsset(
          miniProgramId: scope.miniProgramId,
          version: version,
          assetPath: src,
        );
        // Artifact images are public. Never forward host credentials.
        if (asset.candidateUris.isEmpty) return _imageErrorFallback(context);
        src = asset.candidateUris.first.toString();
        source = 'network';
      } on Exception {
        return _imageErrorFallback(context);
      }
    }
    if (source == 'hostMedia') {
      if (src.isEmpty || src.length > 512) return _imageErrorFallback(context);
      return _MpHostMediaImage(mediaRef: src, node: node, bindings: bindings);
    }
    final headers =
        (node.props['headers'] as Map?)?.cast<String, String>() ??
        const <String, String>{};
    final provider = _imageProvider(
      context,
      box,
      node,
      source,
      src,
      headers: headers,
    );
    if (provider == null) return _imageErrorFallback(context);
    return Image(
      image: provider,
      fit: provider.fit,
      alignment: _mpAlignment(_nodeString(node, 'alignment', 'center')),
      frameBuilder: _imageFrameBuilder,
      semanticLabel: _semanticLabel,
      errorBuilder: (context, _, _) => _imageErrorFallback(context),
    );
  }

  String? get _semanticLabel {
    final label = node.props['semanticLabel'] ?? node.props['alt'];
    return label == null ? null : bindings.resolveString(label as String);
  }

  Widget _imageFrameBuilder(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    final scope = MiniProgramSdkScope.maybeOf(context);
    if (scope != null && !scope.isForeground) return const SizedBox.shrink();
    if (wasSynchronouslyLoaded || frame != null) {
      return _fadeIn(child, wasSynchronouslyLoaded: wasSynchronouslyLoaded);
    }

    final thumb = node.props['thumbnailSrc'] as String?;
    if (thumb == null) return _imageLoadingFallback(context);
    final url = bindings.resolveString(thumb);
    if (url == bindings.resolveString(node.props['src'] as String)) {
      return _imageLoadingFallback(context);
    }
    return LayoutBuilder(
      builder: (context, box) {
        final provider = _imageProvider(
          context,
          box,
          node,
          'network',
          url,
          thumbnail: true,
        );
        if (provider == null) return _imageLoadingFallback(context);
        return Image(
          image: provider,
          fit: provider.fit,
          excludeFromSemantics: true,
          alignment: _mpAlignment(_nodeString(node, 'alignment', 'center')),
          frameBuilder: (context, child, frame, sync) =>
              frame == null && !sync ? _imageLoadingFallback(context) : child,
          errorBuilder: (context, _, _) => _imageLoadingFallback(context),
        );
      },
    );
  }

  Widget _fadeIn(Widget child, {required bool wasSynchronouslyLoaded}) {
    final durationMs = _int(node, 'fadeInDurationMs', fallback: 200);
    if (wasSynchronouslyLoaded || durationMs <= 0) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: durationMs),
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: child,
    );
  }

  Widget _imageLoadingFallback(BuildContext context) {
    final placeholder = node.props['placeholder'] as _MpNode?;
    if (placeholder == null) {
      return const SizedBox.shrink();
    }
    return _MpNodeView(node: placeholder, bindings: bindings);
  }

  Widget _imageErrorFallback(BuildContext context) {
    final error = node.props['error'] as _MpNode?;
    if (error != null) {
      return _MpNodeView(node: error, bindings: bindings);
    }
    final label = _semanticLabel;
    if (label != null && label.isNotEmpty) {
      return Text(label);
    }
    return const Text('Image unavailable');
  }
}

class _MpHostMediaImage extends StatefulWidget {
  const _MpHostMediaImage({
    required this.mediaRef,
    required this.node,
    required this.bindings,
  });

  final String mediaRef;
  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  State<_MpHostMediaImage> createState() => _MpHostMediaImageState();
}

class _MpHostMediaImageState extends State<_MpHostMediaImage> {
  MiniProgramMediaManager? _manager;
  String? _miniProgramId;
  String? _mediaRef;
  Future<MiniProgramMediaPreviewResult>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolvePreview();
  }

  @override
  void didUpdateWidget(covariant _MpHostMediaImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mediaRef != oldWidget.mediaRef) {
      _resolvePreview();
    }
  }

  void _resolvePreview() {
    final scope = MiniProgramSdkScope.maybeOf(context);
    final manager = scope?.mediaManager;
    final miniProgramId = scope?.miniProgramId;
    if (_manager == manager &&
        _miniProgramId == miniProgramId &&
        _mediaRef == widget.mediaRef &&
        _future != null &&
        widget.mediaRef.isNotEmpty) {
      return;
    }
    _manager = manager;
    _miniProgramId = miniProgramId;
    _mediaRef = widget.mediaRef;
    _future = manager == null || miniProgramId == null
        ? null
        : Future<MiniProgramMediaPreviewResult>.sync(
            () => manager.loadPreview(
              miniProgramId: miniProgramId,
              mediaRef: widget.mediaRef,
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) {
      return _errorFallback();
    }
    return FutureBuilder<MiniProgramMediaPreviewResult>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorFallback();
        }
        final result = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done ||
            result == null) {
          return _loadingFallback();
        }
        return LayoutBuilder(
          builder: (context, box) {
            final provider = _imageProvider(
              context,
              box,
              widget.node,
              'hostMedia',
              widget.mediaRef,
              bytes: result.bytes,
            )!;
            return Image(
              image: provider,
              fit: provider.fit,
              alignment: _mpAlignment(
                _nodeString(widget.node, 'alignment', 'center'),
              ),
              semanticLabel: _semanticLabel,
              errorBuilder: (context, _, _) => _errorFallback(),
            );
          },
        );
      },
    );
  }

  String? get _semanticLabel {
    final label =
        widget.node.props['semanticLabel'] ?? widget.node.props['alt'];
    return label == null
        ? null
        : widget.bindings.resolveString(label as String);
  }

  Widget _loadingFallback() {
    final placeholder = widget.node.props['placeholder'] as _MpNode?;
    return placeholder == null
        ? const SizedBox.shrink()
        : _MpNodeView(node: placeholder, bindings: widget.bindings);
  }

  Widget _errorFallback() {
    final error = widget.node.props['error'] as _MpNode?;
    if (error != null) {
      return _MpNodeView(node: error, bindings: widget.bindings);
    }
    final label = _semanticLabel;
    return Text(label == null || label.isEmpty ? 'Image unavailable' : label);
  }
}

class _MpIcon extends StatelessWidget {
  const _MpIcon({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = node.props['semanticLabel'] as String?;
    return _MpIconGlyph(
      name: _string(node, 'name'),
      size: _double(node, 'size', fallback: 20),
      color: node.props['color'] == null
          ? _MpAppBarScope.maybeOf(context)?.foregroundColor ??
                _mpThemeToken(
                  bindings.theme,
                  'icon',
                  fallback: _mpThemeToken(
                    bindings.theme,
                    'textMuted',
                    fallback: const Color(0xFF4B5563),
                  ),
                )
          : _mpColor(
              node.props['color'] as String?,
              fallback: const Color(0xFF4B5563),
            ),
      semanticLabel: semanticLabel == null
          ? null
          : bindings.resolveString(semanticLabel),
    );
  }
}

class _MpIconGlyph extends StatelessWidget {
  const _MpIconGlyph({
    required this.name,
    required this.size,
    required this.color,
    this.semanticLabel,
  });

  final String name;
  final double size;
  final Color color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Icon(
      _mpIconData(name),
      size: size,
      color: color,
      semanticLabel: semanticLabel,
    );
  }
}

BoxFit _mpBoxFit(String value) {
  return switch (value) {
    'contain' => BoxFit.contain,
    'fill' => BoxFit.fill,
    'fitWidth' => BoxFit.fitWidth,
    'fitHeight' => BoxFit.fitHeight,
    'none' => BoxFit.none,
    _ => BoxFit.cover,
  };
}

MpBoundedImage? _imageProvider(
  BuildContext context,
  BoxConstraints box,
  _MpNode node,
  String source,
  String src, {
  Map<String, String> headers = const {},
  bool thumbnail = false,
  Uint8List? bytes,
}) {
  final scope = MiniProgramSdkScope.maybeOf(context);
  if (scope != null && !scope.isForeground) return null;
  final policy = scope?.imagePolicy ?? MiniProgramImagePolicy.defaults;
  if (source == 'network' && !policy.permits(src, headers)) return null;
  if (source == 'asset' && !MpImageRules.validAsset(src)) return null;
  final dpr = MediaQuery.devicePixelRatioOf(context);
  int? pixels(double value) => value.isFinite
      ? (value * dpr).clamp(1, thumbnail ? 256 : 32768).ceil()
      : thumbnail
      ? 256
      : null;
  return MpBoundedImage(
    source: source,
    src: src,
    headers: headers,
    bytes: bytes,
    bundle: source == 'asset' ? DefaultAssetBundle.of(context) : null,
    policy: policy,
    owner: (scope?.miniProgramId ?? '', scope?.miniProgramVersion),
    fit: _mpBoxFit(_nodeString(node, 'fit', 'cover')),
    width: pixels(box.maxWidth),
    height: pixels(box.maxHeight),
    cache:
        scope != null && scope.allowImageCache && node.props['cache'] != false,
    cacheKey: node.props['cacheKey'] as String?,
    resources: scope?.resources,
    workOwner: scope?.workOwner,
  );
}

IconData _mpIconData(String name) {
  final icon = _mpIcons[name];
  if (icon == null) {
    throw MiniProgramRenderException(
      message: 'Unsupported Mp icon "$name".',
      details: <String, dynamic>{'iconName': name},
    );
  }
  return icon;
}

const Map<String, IconData> _mpIcons = <String, IconData>{
  'person': IconData(0xe491, fontFamily: 'MaterialIcons'),
  'settings': IconData(0xe57f, fontFamily: 'MaterialIcons'),
  'chevronRight': IconData(
    0xe15f,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  ),
  'star': IconData(0xe5f9, fontFamily: 'MaterialIcons'),
  'gift': IconData(0xe13e, fontFamily: 'MaterialIcons'),
  'check': IconData(0xe156, fontFamily: 'MaterialIcons'),
  'warning': IconData(0xe6cb, fontFamily: 'MaterialIcons'),
  'info': IconData(0xe33d, fontFamily: 'MaterialIcons'),
  'lock': IconData(0xe3b1, fontFamily: 'MaterialIcons'),
  'mail': IconData(0xe3c4, fontFamily: 'MaterialIcons'),
  'home': IconData(0xf107, fontFamily: 'MaterialIcons'),
  'search': IconData(0xe567, fontFamily: 'MaterialIcons'),
  'history': IconData(0xe314, fontFamily: 'MaterialIcons'),
  'backspace': IconData(
    0xe0c5,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  ),
  'arrowBack': IconData(
    0xe092,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  ),
  'brain': IconData(0xf08b1, fontFamily: 'MaterialIcons'),
  'trophy': IconData(0xf01a, fontFamily: 'MaterialIcons'),
  'timer': IconData(0xf44a, fontFamily: 'MaterialIcons'),
  'close': IconData(0xf647, fontFamily: 'MaterialIcons'),
  'refresh': IconData(0xf00e9, fontFamily: 'MaterialIcons'),
  'bolt': IconData(0xf5ca, fontFamily: 'MaterialIcons'),
  'location': IconData(0xf193, fontFamily: 'MaterialIcons'),
  'menu': IconData(0xf8b6, fontFamily: 'MaterialIcons'),
  'add': IconData(0xe047, fontFamily: 'MaterialIcons'),
  'delete': IconData(0xe1b9, fontFamily: 'MaterialIcons'),
  'edit': IconData(0xe21a, fontFamily: 'MaterialIcons'),
  'note': IconData(
    0xe449,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  ),
  'sunny': IconData(0xf4bc, fontFamily: 'MaterialIcons'),
  'cloudy': IconData(0xef62, fontFamily: 'MaterialIcons'),
  'rain': IconData(0xf46d, fontFamily: 'MaterialIcons'),
  'thunderstorm': IconData(0xf071b, fontFamily: 'MaterialIcons'),
  'waterDrop': IconData(0xf0695, fontFamily: 'MaterialIcons'),
  'wind': IconData(0xf542, fontFamily: 'MaterialIcons'),
  'thermometer': IconData(0xf022c, fontFamily: 'MaterialIcons'),
  'snow': IconData(0xe037, fontFamily: 'MaterialIcons'),
  'fog': IconData(0xf0505, fontFamily: 'MaterialIcons'),
  'public': IconData(0xe4f0, fontFamily: 'MaterialIcons'),
};
