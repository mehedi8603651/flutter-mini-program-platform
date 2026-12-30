part of '../mp_screen_renderer.dart';

class _MpScreenView extends StatelessWidget {
  const _MpScreenView({required this.screen});

  final _MpScreen screen;

  @override
  Widget build(BuildContext context) {
    var bindings = _MpRenderBindings(
      scope: MiniProgramSdkScope.maybeOf(context),
      screenId: screen.screenId,
    );
    var root = screen.root;
    while (root.type == 'theme') {
      bindings = bindings.copyWith(
        theme: (bindings.theme ?? const _MpThemeData()).merge(
          _MpThemeData.fromNode(root),
        ),
      );
      root = root.children.single;
    }
    if (root.type == 'refreshIndicator') {
      return SafeArea(
        child: _MpRefreshViewport(node: root, bindings: bindings),
      );
    }
    if (root.type == 'page') {
      return _MpNodeView(node: root, bindings: bindings);
    }
    if (root.type == 'scrollSections') {
      return SafeArea(
        child: _MpNodeView(node: root, bindings: bindings),
      );
    }
    final viewport = _mpCollectionViewport(
      root,
      bindings,
      const EdgeInsets.all(18),
    );
    if (viewport != null) return SafeArea(child: viewport);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        child: _MpNodeView(node: root, bindings: bindings),
      ),
    );
  }
}

enum _MpParentKind { normal, stack }

class _MpNodeView extends StatelessWidget {
  const _MpNodeView({
    super.key,
    required this.node,
    required this.bindings,
    this.parentKind = _MpParentKind.normal,
    this.asSliver = false,
  });

  final _MpNode node;
  final _MpRenderBindings bindings;
  final _MpParentKind parentKind;
  final bool asSliver;

  @override
  Widget build(BuildContext context) {
    if (bindings.scope != null && !bindings.scope!.isForeground) {
      return _buildNode(context);
    }
    final state = bindings.scope?.stateManager;
    final name = _componentName(node.type);
    final paths = <String>{
      ...node.stateBindingPaths,
      for (final variant in [
        node.props['variant'],
        if (node.props['style'] is Map) (node.props['style'] as Map)['inherit'],
        if (node.type == 'richText')
          for (final style in _spanStyles(node.props['spans'] as List))
            style['inherit'],
        if (name != null) name,
        if (name == 'input') ...['fieldLabel', 'fieldHint', 'fieldError'],
        if (name == 'navigation') 'navigationLabel',
      ].whereType<String>())
        for (final layer in _variantLayers(bindings.theme, variant))
          ..._stateBindingPaths(layer),
      if (name != null) ..._stateBindingPaths(bindings.theme?.components[name]),
    };
    if (state == null ||
        node.type == 'condition' ||
        node.type == 'countdown' ||
        paths.isEmpty) {
      return _buildNode(context);
    }
    return AnimatedBuilder(
      animation: Listenable.merge(paths.map(state.watch).toList()),
      builder: (context, _) => _buildNode(context),
    );
  }

  Widget _buildNode(BuildContext context) {
    final node = _styledComponent(this.node, bindings);
    final custom = _componentContent(context, node, bindings);
    if (custom != null) return custom;
    final result = switch (node.type) {
      'column' => _MpColumn(node: node, bindings: bindings),
      'row' => _MpRow(node: node, bindings: bindings),
      'text' ||
      'heading' ||
      'mathText' ||
      'formula' => _MpText(node: node, bindings: bindings),
      'richText' => _MpRichText(node: node, bindings: bindings),
      'constrainedBox' ||
      'fractionallySizedBox' ||
      'fittedBox' ||
      'clipRect' ||
      'clipRRect' ||
      'clipOval' ||
      'expand' ||
      'shrink' ||
      'square' => _mpDesignBox(node, bindings),
      'sizedBox' => SizedBox(
        width: (node.props['width'] as num?)?.toDouble(),
        height: (node.props['height'] as num?)?.toDouble(),
      ),
      'image' => _MpImage(node: node, bindings: bindings),
      'qrCode' => _MpQrCode(node: node, bindings: bindings),
      'videoView' => _MpVideoView(node: node, bindings: bindings),
      'lazy' => _MpLazySection(node: node, bindings: bindings),
      'lazyChunk' => _MpLazyChunk(
        node: node,
        bindings: bindings,
        asSliver: asSliver,
      ),
      'initialize' => _MpInitialize(node: node, bindings: bindings),
      'condition' => _MpCondition(node: node, bindings: bindings),
      'countdown' => _MpCountdown(node: node, bindings: bindings),
      'stateScope' => _MpStateScope(node: node, bindings: bindings),
      'brightnessScope' => _MpBrightnessScope(node: node, bindings: bindings),
      'actionScope' => _MpActionScope(node: node, bindings: bindings),
      'skeleton' => _MpSkeleton(node: node, bindings: bindings),
      'card' => _MpCard(node: node, bindings: bindings),
      'theme' => _MpTheme(node: node, bindings: bindings),
      'padding' => Padding(
        padding: _mpInsets(node.props['padding'] as Map<String, dynamic>?),
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'align' => Align(
        alignment: _mpAlignment(_string(node, 'alignment')),
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'center' => Center(
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'spacer' => const SizedBox.shrink(),
      'expanded' => _MpNodeView(node: node.children.single, bindings: bindings),
      'flexible' => _MpNodeView(node: node.children.single, bindings: bindings),
      'container' => _MpContainer(node: node, bindings: bindings),
      'page' => _MpPage(node: node, bindings: bindings),
      'responsive' => _MpResponsive(node: node, bindings: bindings),
      'constrainedContent' => _MpConstrainedContent(
        node: node,
        bindings: bindings,
      ),
      'appBar' => _MpAppBar(node: node, bindings: bindings),
      'bottomNavigationBar' ||
      'tabBar' => _MpBottomNavigationBar(node: node, bindings: bindings),
      'scrollView' => _MpScrollView(node: node, bindings: bindings),
      'scrollSections' => _MpScrollSections(node: node, bindings: bindings),
      'gesture' => _MpGesture(node: node, bindings: bindings),
      'transform' => _MpTransform(node: node, bindings: bindings),
      'canvas' => _MpCanvas(node: node, bindings: bindings),
      'animatedScale' ||
      'animatedRotation' ||
      'animatedSlide' ||
      'animatedAlign' ||
      'animatedPadding' ||
      'animatedPositioned' ||
      'animatedContainer' ||
      'animatedSwitcher' ||
      'animatedOpacity' ||
      'animatedSize' => _MpMotion(node: node, bindings: bindings),
      'listView' => _MpListView(node: node, bindings: bindings),
      'repeat' => _MpRepeat(node: node, bindings: bindings, asSliver: asSliver),
      'lineChart' => _MpLineChart(node: node, bindings: bindings),
      'refreshIndicator' => _MpNodeView(
        node: node.children.single,
        bindings: bindings,
      ),
      'safeArea' => SafeArea(
        left: _bool(node, 'left'),
        top: _bool(node, 'top'),
        right: _bool(node, 'right'),
        bottom: _bool(node, 'bottom'),
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'visibility' => _MpVisibility(node: node, bindings: bindings),
      'opacity' => Opacity(
        opacity: _double(node, 'opacity', fallback: 1),
        alwaysIncludeSemantics: _bool(node, 'alwaysIncludeSemantics'),
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'aspectRatio' => AspectRatio(
        aspectRatio: _double(node, 'aspectRatio', fallback: 1),
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'stack' => _MpStack(node: node, bindings: bindings),
      'positioned' =>
        parentKind == _MpParentKind.stack
            ? _MpPositioned(node: node, bindings: bindings)
            : _MpNodeView(node: node.children.single, bindings: bindings),
      'divider' => _MpDivider(node: node, bindings: bindings),
      'icon' => _MpIcon(node: node, bindings: bindings),
      'listTile' => _MpListTile(node: node, bindings: bindings),
      'chip' => _MpChip(node: node, bindings: bindings),
      'badge' => _MpBadge(node: node, bindings: bindings),
      'alert' => _MpAlert(node: node, bindings: bindings),
      'avatar' => _MpAvatar(node: node, bindings: bindings),
      'grid' => _MpGrid(node: node, bindings: bindings, asSliver: asSliver),
      'wrap' => _MpWrap(node: node, bindings: bindings),
      'progress' => _MpProgress(node: node, bindings: bindings),
      'emptyState' => _MpEmptyState(node: node, bindings: bindings),
      'section' => _MpSection(node: node, bindings: bindings),
      'primaryButton' => _MpButton(
        node: node,
        primary: true,
        bindings: bindings,
      ),
      'secondaryButton' => _MpButton(
        node: node,
        primary: false,
        bindings: bindings,
      ),
      'button' => _MpButton(node: node, primary: false, bindings: bindings),
      'tap' => _MpActionTap(
        label: bindings.resolveString(_string(node, 'semanticLabel')),
        action: node.props['action'] as _MpAction,
        bindings: bindings,
        child: _MpNodeView(node: node.children.single, bindings: bindings),
      ),
      'iconButton' => _MpIconButton(node: node, bindings: bindings),
      'floatingActionButton' => _MpFloatingActionButton(
        node: node,
        bindings: bindings,
      ),
      'textInput' => _MpTextInputField(
        node: node,
        multiline: false,
        bindings: bindings,
      ),
      'searchInput' => _MpSearchInputField(node: node, bindings: bindings),
      'searchField' => _MpStateSearchField(node: node, bindings: bindings),
      'stateTextField' => _MpStateTextField(node: node, bindings: bindings),
      'textArea' => _MpTextInputField(
        node: node,
        multiline: true,
        bindings: bindings,
      ),
      'dropdown' => _MpDropdownField(node: node),
      'checkbox' => _MpCheckboxField(node: node),
      'radioGroup' => _MpRadioGroupField(node: node),
      'dateField' ||
      'timeField' ||
      'dateRangeField' => _MpDateTimeField(node: node, bindings: bindings),
      'form' => _MpForm(node: node, bindings: bindings),
      'formSubmit' => _MpFormSubmitButton(node: node, bindings: bindings),
      'authBuilder' => _MpAuthBuilder(node: node, bindings: bindings),
      'backendBuilder' => _MpBackendBuilder(node: node, bindings: bindings),
      'pagedBackendBuilder' => _MpPagedBackendBuilder(
        node: node,
        bindings: bindings,
      ),
      'stateBuilder' => _MpStateBuilder(node: node, bindings: bindings),
      _ => throw MiniProgramRenderException(
        message: 'Unsupported Mp node type "${node.type}".',
        details: <String, dynamic>{'nodeType': node.type},
      ),
    };
    if (!_componentFields.contains(node.type)) return result;
    final enabled = bindings.resolveValue(node.props['fieldEnabled']) != false;
    final locked =
        !enabled || bindings.resolveValue(node.props['readOnly']) == true;
    final editable = const {
      'textInput',
      'textArea',
      'stateTextField',
      'searchInput',
      'searchField',
    }.contains(node.type);
    return _FieldPresentation(
      node: node,
      bindings: bindings,
      child: Semantics(
        enabled: enabled,
        readOnly: locked,
        child: IgnorePointer(
          ignoring: !enabled || (locked && !editable),
          child: ExcludeFocus(excluding: !enabled, child: result),
        ),
      ),
    );
  }
}
