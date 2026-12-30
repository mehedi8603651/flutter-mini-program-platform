import 'features/maps/maps_actions.dart';
import 'features/bluetooth/bluetooth_actions.dart';
import 'features/nfc/nfc_actions.dart';
import 'features/date_time/date_time_nodes.dart';
import 'features/system/system_actions.dart';
import 'core/mp_action.dart';
import 'core/mp_node.dart';
import 'features/auth/auth_actions.dart';
import 'features/auth/auth_nodes.dart';
import 'features/backend/backend_actions.dart';
import 'features/backend/backend_nodes.dart';
import 'features/backend/search.dart';
import 'features/cache/cache_actions.dart';
import 'features/camera/camera_actions.dart';
import 'features/gallery/gallery_actions.dart';
import 'features/microphone/microphone_actions.dart';
import 'features/charts/chart_nodes.dart';
import 'features/collections/collection_nodes.dart';
import 'features/collections/scroll_section_nodes.dart';
import 'features/composition/action_actions.dart';
import 'features/content/display_nodes.dart';
import 'features/content/image_models.dart';
import 'features/content/image_nodes.dart';
import 'features/content/text_nodes.dart';
import 'features/shared/design_models.dart';
import 'features/controls/button_nodes.dart';
import 'features/controls/component_styles.dart';
import 'features/controls/bottom_navigation_bar_nodes.dart';
import 'features/controls/floating_action_button_nodes.dart';
import 'features/controls/list_tile_nodes.dart';
import 'features/controls/selection_nodes.dart';
import 'features/data/data_actions.dart';
import 'features/display/display_nodes.dart';
import 'features/feedback/feedback_actions.dart';
import 'features/overlays/overlay_actions.dart';
import 'features/file/file_actions.dart';
import 'features/flashlight/flashlight_actions.dart';
import 'features/forms/form_models.dart';
import 'features/forms/form_nodes.dart';
import 'features/layout/app_bar_nodes.dart';
import 'features/layout/canvas_nodes.dart';
import 'features/layout/layout_nodes.dart';
import 'features/layout/motion_nodes.dart';
import 'features/layout/interaction_nodes.dart';
import 'features/layout/decoration_models.dart';
import 'features/layout/responsive_models.dart';
import 'features/lazy/lazy_nodes.dart';
import 'features/lifecycle/lifecycle_nodes.dart';
import 'features/lifecycle/timer_nodes.dart';
import 'features/location/location_actions.dart';
import 'features/math/math_actions.dart';
import 'features/media/media_actions.dart';
import 'features/media_playback/audio_actions.dart';
import 'features/media_playback/media_sources.dart';
import 'features/media_playback/video.dart';
import 'features/qr/qr.dart';
import 'features/share/share_actions.dart';
import 'features/navigation/navigation_actions.dart';
import 'features/navigation/router_actions.dart';
import 'features/skeleton/skeleton_nodes.dart';
import 'features/state/state_actions.dart';
import 'features/theme/theme_nodes.dart';

export 'features/bluetooth/bluetooth_actions.dart' show MpBluetoothActions;
export 'features/nfc/nfc_actions.dart' show MpNfcActions;
export 'features/maps/maps_actions.dart'
    show MpMapsActions, MpMapCoordinateSystem, MpMapTravelMode;
export 'features/date_time/date_time_nodes.dart' show MpDateTime;
export 'features/overlays/overlay_actions.dart'
    show MpDrawerActions, MpSheetActions, MpDialogActions;
export 'features/system/system_actions.dart'
    show
        MpClipboardActions,
        MpVibrationActions,
        MpVibrationEffect,
        MpPhoneActions;
export 'features/auth/auth_actions.dart' show MpAuthActions;
export 'features/backend/backend_actions.dart' show MpBackendActions;
export 'features/backend/search.dart' show MpSearch;
export 'features/cache/cache_actions.dart'
    show MpCacheActions, MpCacheBucketActions;
export 'features/camera/camera_actions.dart' show MpCameraActions;
export 'features/gallery/gallery_actions.dart' show MpGalleryActions;
export 'features/microphone/microphone_actions.dart' show MpMicrophoneActions;
export 'features/composition/action_actions.dart' show MpActionActions;
export 'features/controls/component_styles.dart';
export 'features/layout/motion_nodes.dart' show MpCurve;
export 'features/controls/floating_action_button_nodes.dart'
    show MpFloatingActionButton;
export 'features/controls/bottom_navigation_bar_nodes.dart'
    show MpBottomNavigationItem, MpTabItem;
export 'features/layout/decoration_models.dart';
export 'features/layout/canvas_nodes.dart' show MpCanvasPoint, MpDraw;
export 'features/data/data_actions.dart' show MpDataActions;
export 'features/display/display_nodes.dart' show MpDisplay;
export 'features/forms/form_models.dart' show MpOption;
export 'features/lifecycle/timer_nodes.dart' show MpTimer;
export 'features/location/location_actions.dart' show MpLocationActions;
export 'features/layout/responsive_models.dart' show MpResponsiveBreakpoints;
export 'features/file/file_actions.dart' show MpFileActions;
export 'features/flashlight/flashlight_actions.dart' show MpFlashlightActions;
export 'features/qr/qr.dart' show MpQr;
export 'features/share/share_actions.dart' show MpShareActions;
export 'features/math/math_actions.dart' show MpMathActions;
export 'features/media/media_actions.dart' show MpMediaActions;
export 'features/media_playback/audio_actions.dart' show MpAudioActions;
export 'features/media_playback/media_sources.dart'
    show MpAudioSource, MpVideoSource;
export 'features/media_playback/video.dart' show MpVideoActions;
export 'features/shared/design_models.dart';
export 'features/navigation/navigation_actions.dart' show MpNavigationActions;
export 'features/navigation/router_actions.dart' show MpRouterActions;
export 'features/state/state_actions.dart' show MpStateActions;

/// Author-friendly namespace for Mp widget and action builders.
abstract final class Mp {
  /// Opens and closes custom left/right side panels.
  static const drawer = MpDrawerActions();

  /// Opens and closes custom bottom/top sheets.
  static const sheet = MpSheetActions();

  /// Alerts, confirmations, custom dialogs, and explicit dismissal.
  static const dialog = MpDialogActions();

  /// Standalone standard, small, large, and extended floating action buttons.
  static const floatingActionButton = MpFloatingActionButton();

  /// Pure-Dart date, time, and date-range selection fields.
  static const dateTime = MpDateTime();

  /// Shop pins and route planning in a host-approved external map app.
  static const maps = MpMapsActions();

  /// Optional host-controlled foreground Bluetooth Low Energy operations.
  static const bluetooth = MpBluetoothActions();

  /// Optional host-controlled foreground NDEF tag reading.
  static const nfc = MpNfcActions();

  /// Explicit host-approved clipboard access.
  static const clipboard = MpClipboardActions();

  /// Short system haptic effects.
  static const vibration = MpVibrationActions();

  /// Opens user-controlled system dialing UI.
  static const phone = MpPhoneActions();

  /// User-initiated gallery photo selection and cancellation.
  static const gallery = MpGalleryActions();

  /// User-initiated foreground voice recording, stop, and cancellation.
  static const microphone = MpMicrophoneActions();

  /// Email authentication actions.
  static const auth = MpAuthActions();

  /// Publisher API actions.
  static const backend = MpBackendActions();

  /// Backend search and typeahead helpers.
  static const search = MpSearch();

  /// Mini-program screen navigation actions.
  static const navigation = MpNavigationActions();

  /// Mini-program route actions with params/results support.
  static const router = MpRouterActions();

  /// Mini-program memory state actions.
  static const state = MpStateActions();

  /// Safe, offline mathematical actions.
  static const math = MpMathActions();

  /// Artifact-local JSON data actions.
  static const data = MpDataActions();

  /// Host-controlled, lifecycle-owned display behavior.
  static const display = MpDisplay();

  /// Host-controlled one-time location actions.
  static const location = MpLocationActions();

  /// Publisher file upload, download, and cancellation actions.
  static const file = MpFileActions();

  /// Host-controlled still-photo capture actions.
  static const camera = MpCameraActions();

  /// App-owned temporary host media actions.
  static const media = MpMediaActions();

  /// Headless foreground audio playback actions.
  static const audio = MpAudioActions();

  /// Inline video playback actions.
  static const video = MpVideoActions();

  /// Host-controlled foreground flashlight actions.
  static const flashlight = MpFlashlightActions();

  /// QR code generation and host-controlled scanning.
  static const qr = MpQr();

  /// Host-controlled platform sharing actions.
  static const share = MpShareActions();

  /// Lifecycle-owned timer nodes.
  static const timer = MpTimer();

  /// Mini-program host-managed cache actions.
  static const cache = MpCacheActions();

  /// Generic action composition helpers.
  static const action = MpActionActions();

  /// Static loading placeholder builders.
  static const skeleton = MpSkeleton();

  /// Lazy-loading section builders.
  static const lazy = MpLazy();

  /// Creates a vertical layout.
  static MpNode column({
    required List<MpNode> children,
    MpMainAxisAlignment? mainAxisAlignment,
    MpCrossAxisAlignment? crossAxisAlignment,
    MpMainAxisSize? mainAxisSize,
    Object? spacing,
    String? textDirection,
    String? verticalDirection,
  }) => buildFlexNode(
    direction: 'vertical',
    children: children,
    mainAxisAlignment: mainAxisAlignment,
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
    spacing: spacing,
    textDirection: textDirection,
    verticalDirection: verticalDirection,
  );
  static MpNode row({
    required List<MpNode> children,
    MpMainAxisAlignment? mainAxisAlignment,
    MpCrossAxisAlignment? crossAxisAlignment,
    MpMainAxisSize? mainAxisSize,
    Object? spacing,
    String? textDirection,
    String? verticalDirection,
  }) => buildFlexNode(
    direction: 'horizontal',
    children: children,
    mainAxisAlignment: mainAxisAlignment,
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
    spacing: spacing,
    textDirection: textDirection,
    verticalDirection: verticalDirection,
  );
  static MpNode flex({
    required String direction,
    required List<MpNode> children,
    MpMainAxisAlignment? mainAxisAlignment,
    MpCrossAxisAlignment? crossAxisAlignment,
    MpMainAxisSize? mainAxisSize,
    Object? spacing,
    String? textDirection,
    String? verticalDirection,
  }) => buildFlexNode(
    direction: direction,
    children: children,
    mainAxisAlignment: mainAxisAlignment,
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
    spacing: spacing,
    textDirection: textDirection,
    verticalDirection: verticalDirection,
  );
  static MpNode constrainedBox({
    required MpNode child,
    required MpConstraints constraints,
  }) => buildDesignBox('constrainedBox', child, {'constraints': constraints});
  static MpNode fractionallySizedBox({
    required MpNode child,
    num? widthFactor,
    num? heightFactor,
    String alignment = 'center',
  }) => buildDesignBox('fractionallySizedBox', child, {
    'alignment': alignment,
    if (widthFactor != null) 'widthFactor': widthFactor,
    if (heightFactor != null) 'heightFactor': heightFactor,
  });
  static MpNode fittedBox({
    required MpNode child,
    String fit = 'contain',
    String alignment = 'center',
    bool clip = false,
  }) => buildDesignBox('fittedBox', child, {
    'fit': fit,
    'alignment': alignment,
    'clip': clip,
  });
  static MpNode clipRect({required MpNode child}) =>
      buildDesignBox('clipRect', child, {});
  static MpNode clipOval({required MpNode child}) =>
      buildDesignBox('clipOval', child, {});
  static MpNode clipRRect({
    required MpNode child,
    required MpBorderRadius borderRadius,
  }) => buildDesignBox('clipRRect', child, {'borderRadius': borderRadius});
  static MpNode expand({MpNode? child}) => buildDesignBox('expand', child, {});
  static MpNode shrink({MpNode? child}) => buildDesignBox('shrink', child, {});
  static MpNode square({MpNode? child, required num dimension}) =>
      buildDesignBox('square', child, {'dimension': dimension});

  /// Creates body text.
  static MpNode text(
    String data, {
    bool selectable = false,
    MpTextStyle? style,
    MpTextStyle? medium,
    MpTextStyle? expanded,
    String? semanticLabel,
    MpTextWidthBasis? textWidthBasis,
    MpLeadingDistribution? leadingDistribution,
    bool? applyHeightToFirstAscent,
    bool? applyHeightToLastDescent,
    num? strutHeight,
    bool autoSize = false,
    num? minFontSize,
    bool expandable = false,
    String? moreLabel,
    String? lessLabel,
    String? ellipsis,
    num? size,
    String? color,
    String weight = 'regular',
    String align = 'start',
    int? maxLines,
    String overflow = 'clip',
    bool softWrap = true,
    num? lineHeight,
    String textDirection = 'auto',
    String? locale,
    String? variant,
  }) => buildTextNode(
    data,
    selectable: selectable,
    style: style,
    medium: medium,
    expanded: expanded,
    semanticLabel: semanticLabel,
    textWidthBasis: textWidthBasis,
    leadingDistribution: leadingDistribution,
    applyHeightToFirstAscent: applyHeightToFirstAscent,
    applyHeightToLastDescent: applyHeightToLastDescent,
    strutHeight: strutHeight,
    autoSize: autoSize,
    minFontSize: minFontSize,
    expandable: expandable,
    moreLabel: moreLabel,
    lessLabel: lessLabel,
    ellipsis: ellipsis,
    size: size,
    color: color,
    weight: weight,
    align: align,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
    lineHeight: lineHeight,
    textDirection: textDirection,
    locale: locale,
    variant: variant,
  );

  /// Creates mixed styled inline text.
  static MpNode richText({
    bool selectable = false,
    MpTextStyle? style,
    MpTextStyle? medium,
    MpTextStyle? expanded,
    String? semanticLabel,
    MpTextWidthBasis? textWidthBasis,
    MpLeadingDistribution? leadingDistribution,
    bool? applyHeightToFirstAscent,
    bool? applyHeightToLastDescent,
    num? strutHeight,
    int? maxLines,
    String overflow = 'clip',
    bool softWrap = true,
    String? locale,
    String? variant,
    required List<MpInlineSpan> spans,
    String align = 'start',
    String textDirection = 'auto',
  }) => buildRichTextNode(
    selectable: selectable,
    style: style,
    medium: medium,
    expanded: expanded,
    semanticLabel: semanticLabel,
    textWidthBasis: textWidthBasis,
    leadingDistribution: leadingDistribution,
    applyHeightToFirstAscent: applyHeightToFirstAscent,
    applyHeightToLastDescent: applyHeightToLastDescent,
    strutHeight: strutHeight,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
    locale: locale,
    variant: variant,
    spans: spans,
    align: align,
    textDirection: textDirection,
  );

  /// Creates a paragraph with inline LaTeX delimited by `\(...\)`.
  static MpNode mathText(
    String data, {
    num? size,
    String? color,
    String weight = 'regular',
    String align = 'start',
    num? lineHeight,
    String? variant,
  }) => buildMathNode(
    data,
    display: false,
    size: size,
    color: color,
    weight: weight,
    align: align,
    lineHeight: lineHeight,
    variant: variant,
  );

  /// Creates a standalone, display-style LaTeX formula.
  static MpNode formula(
    String data, {
    num? size,
    String? color,
    String weight = 'regular',
    String align = 'center',
    String? variant,
  }) => buildMathNode(
    data,
    display: true,
    size: size,
    color: color,
    weight: weight,
    align: align,
    variant: variant,
  );

  /// Creates heading text.
  static MpNode heading(
    String data, {
    bool selectable = false,
    MpTextStyle? style,
    MpTextStyle? medium,
    MpTextStyle? expanded,
    String? semanticLabel,
    MpTextWidthBasis? textWidthBasis,
    MpLeadingDistribution? leadingDistribution,
    bool? applyHeightToFirstAscent,
    bool? applyHeightToLastDescent,
    num? strutHeight,
    bool autoSize = false,
    num? minFontSize,
    bool expandable = false,
    String? moreLabel,
    String? lessLabel,
    String? ellipsis,
    int level = 1,
    num? size,
    String? color,
    String weight = 'bold',
    String align = 'start',
    int? maxLines,
    String overflow = 'clip',
    bool softWrap = true,
    num? lineHeight,
    String textDirection = 'auto',
    String? locale,
    String? variant,
  }) => buildTextNode(
    data,
    selectable: selectable,
    style: style,
    medium: medium,
    expanded: expanded,
    semanticLabel: semanticLabel,
    textWidthBasis: textWidthBasis,
    leadingDistribution: leadingDistribution,
    applyHeightToFirstAscent: applyHeightToFirstAscent,
    applyHeightToLastDescent: applyHeightToLastDescent,
    strutHeight: strutHeight,
    autoSize: autoSize,
    minFontSize: minFontSize,
    expandable: expandable,
    moreLabel: moreLabel,
    lessLabel: lessLabel,
    ellipsis: ellipsis,
    level: level,
    size: size,
    color: color,
    weight: weight,
    align: align,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
    lineHeight: lineHeight,
    textDirection: textDirection,
    locale: locale,
    variant: variant,
  );

  /// Applies lightweight theme tokens to [child].
  static MpNode theme({
    MpThemeData? data,
    required MpNode child,
    Map<String, String>? colors,
    Map<String, Map<String, Object?>>? typography,
    Map<String, num>? spacing,
    Map<String, num>? radii,
  }) => buildThemeNode(
    data: data,
    child: child,
    colors: colors,
    typography: typography,
    spacing: spacing,
    radii: radii,
  );

  /// Creates fixed empty space.
  static MpNode sizedBox({num? width, num? height}) =>
      buildSizedBoxNode(width: width, height: height);

  /// Creates padding around [child].
  static MpNode padding({
    required MpNode child,
    num? all,
    num? horizontal,
    num? vertical,
    num? left,
    num? top,
    num? right,
    num? bottom,
  }) => buildPaddingNode(
    child: child,
    all: all,
    horizontal: horizontal,
    vertical: vertical,
    left: left,
    top: top,
    right: right,
    bottom: bottom,
  );

  /// Aligns [child] within the available space.
  static MpNode align({required MpNode child, String alignment = 'center'}) =>
      buildAlignNode(child: child, alignment: alignment);

  /// Centers [child] within the available space.
  static MpNode center({required MpNode child}) =>
      buildCenterNode(child: child);

  /// Creates flexible empty space inside Mp row or column.
  static MpNode spacer({int flex = 1}) => buildSpacerNode(flex: flex);

  /// Expands [child] inside a bounded Mp row or column.
  static MpNode expanded({required MpNode child, int flex = 1}) =>
      buildExpandedNode(child: child, flex: flex);

  /// Sizes [child] flexibly inside a bounded Mp row or column.
  static MpNode flexible({
    required MpNode child,
    int flex = 1,
    String fit = 'loose',
  }) => buildFlexibleNode(child: child, flex: flex, fit: fit);

  /// Creates a styled container around [child].
  static MpNode container({
    MpInsets? padding,
    MpInsets? margin,
    MpDecoration? decoration,
    MpConstraints? constraints,
    String? alignment,
    required MpNode child,
    num? width,
    num? height,
    num? paddingAll,
    num? paddingHorizontal,
    num? paddingVertical,
    num? paddingLeft,
    num? paddingTop,
    num? paddingRight,
    num? paddingBottom,
    String? backgroundColor,
    String? borderColor,
    num? borderWidth,
    num? borderRadius,
    MpLinearGradient? gradient,
    List<MpBoxShadow> shadows = const [],
    bool clip = false,
  }) => buildContainerNode(
    padding: padding,
    margin: margin,
    decoration: decoration,
    constraints: constraints,
    alignment: alignment,
    child: child,
    width: width,
    height: height,
    paddingAll: paddingAll,
    paddingHorizontal: paddingHorizontal,
    paddingVertical: paddingVertical,
    paddingLeft: paddingLeft,
    paddingTop: paddingTop,
    paddingRight: paddingRight,
    paddingBottom: paddingBottom,
    backgroundColor: backgroundColor,
    borderColor: borderColor,
    borderWidth: borderWidth,
    borderRadius: borderRadius,
    gradient: gradient,
    shadows: shadows,
    clip: clip,
  );

  /// Creates a nested or section-level scroll view.
  static MpNode scrollView({
    String direction = 'vertical',
    bool reverse = false,
    bool scrollable = true,
    required MpNode child,
    num? paddingAll,
    num? paddingHorizontal,
    num? paddingVertical,
    num? paddingLeft,
    num? paddingTop,
    num? paddingRight,
    num? paddingBottom,
  }) => buildScrollViewNode(
    direction: direction,
    reverse: reverse,
    scrollable: scrollable,
    child: child,
    paddingAll: paddingAll,
    paddingHorizontal: paddingHorizontal,
    paddingVertical: paddingVertical,
    paddingLeft: paddingLeft,
    paddingTop: paddingTop,
    paddingRight: paddingRight,
    paddingBottom: paddingBottom,
  );

  /// Combines banners, pinned headers and lazy sections in one viewport.
  ///
  /// Use a distinct [scrollKey] for each viewport on a screen.
  static MpNode scrollSections({
    required String scrollKey,
    required List<MpNode> sections,
  }) => buildScrollSectionsNode(scrollKey: scrollKey, sections: sections);

  /// Pins a header to the top of its owning [scrollSections] viewport.
  static MpNode pinnedHeader({required MpNode child}) =>
      buildPinnedHeaderNode(child: child);

  /// Builds only the items near the viewport from a list binding.
  static MpNode sliverList({
    required String source,
    required MpNode itemTemplate,
    String? itemKeyPath,
    MpNode? empty,
    int limit = 100,
    num spacing = 0,
  }) => buildSliverCollectionNode(
    source: source,
    itemTemplate: itemTemplate,
    itemKeyPath: itemKeyPath,
    empty: empty,
    limit: limit,
    spacing: spacing,
  );

  /// Builds a lazy grid with a fixed number of columns and row height.
  static MpNode sliverGrid({
    required String source,
    required MpNode itemTemplate,
    required num itemExtent,
    int columns = 2,
    String? itemKeyPath,
    MpNode? empty,
    int limit = 100,
    num spacing = 8,
  }) => buildSliverCollectionNode(
    source: source,
    itemTemplate: itemTemplate,
    itemKeyPath: itemKeyPath,
    empty: empty,
    limit: limit,
    spacing: spacing,
    columns: columns,
    itemExtent: itemExtent,
  );

  /// Adds long press, swipe, or drag actions to a component.
  ///
  /// The child can bind to `{{gesture.delta}}` while dragging. A qualifying
  /// swipe takes precedence over [onDragEnd].
  static MpNode gesture({
    required MpNode child,
    MpAction? onLongPress,
    MpAction? onSwipeLeft,
    MpAction? onSwipeRight,
    MpAction? onTap,
    MpAction? onDoubleTap,
    MpAction? onDragStart,
    MpAction? onDragUpdate,
    MpAction? onSwipeUp,
    MpAction? onSwipeDown,
    MpAction? onScaleStart,
    MpAction? onScaleUpdate,
    MpAction? onScaleEnd,
    MpAction? onPanStart,
    MpAction? onPanUpdate,
    MpAction? onPanEnd,
    MpAction? onDragEnd,
    String dragAxis = 'horizontal',
    num swipeThreshold = 64,
    String? semanticLabel,
    String? longPressHint,
    String? swipeLeftLabel,
    String? swipeRightLabel,
  }) => buildGestureNode(
    child: child,
    onLongPress: onLongPress,
    onSwipeLeft: onSwipeLeft,
    onSwipeRight: onSwipeRight,
    onTap: onTap,
    onDoubleTap: onDoubleTap,
    onDragStart: onDragStart,
    onDragUpdate: onDragUpdate,
    onSwipeUp: onSwipeUp,
    onSwipeDown: onSwipeDown,
    onScaleStart: onScaleStart,
    onScaleUpdate: onScaleUpdate,
    onScaleEnd: onScaleEnd,
    onPanStart: onPanStart,
    onPanUpdate: onPanUpdate,
    onPanEnd: onPanEnd,
    onDragEnd: onDragEnd,
    dragAxis: dragAxis,
    swipeThreshold: swipeThreshold,
    semanticLabel: semanticLabel,
    longPressHint: longPressHint,
    swipeLeftLabel: swipeLeftLabel,
    swipeRightLabel: swipeRightLabel,
  );

  /// Translates, scales and rotates a child at paint time.
  ///
  /// Numeric values may be full bindings. The layout size stays the same.
  static MpNode transform({
    required MpNode child,
    Object translateX = 0,
    Object translateY = 0,
    Object scale = 1,
    Object rotationDegrees = 0,
    String alignment = 'center',
  }) => buildTransformNode(
    child: child,
    translateX: translateX,
    translateY: translateY,
    scale: scale,
    rotationDegrees: rotationDegrees,
    alignment: alignment,
  );

  /// Draws commands in a coordinate space scaled to the available width.
  static MpNode canvas({
    required List<MpDraw> commands,
    num viewWidth = 100,
    num viewHeight = 100,
    num? width,
    String? semanticLabel,
    String? semanticValue,
  }) => buildCanvasNode(
    commands: commands,
    viewWidth: viewWidth,
    viewHeight: viewHeight,
    width: width,
    semanticLabel: semanticLabel,
    semanticValue: semanticValue,
  );

  /// Fades to a number between 0 and 1 or a full binding to that number.
  /// At zero opacity, the child keeps its space and cannot receive input.
  static MpNode animatedScale({
    required MpNode child,
    required Object scale,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedScale',
    child,
    {'scale': scale},
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedRotation({
    required MpNode child,
    required Object turns,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedRotation',
    child,
    {'turns': turns},
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedSlide({
    required MpNode child,
    required Object dx,
    Object dy = 0,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedSlide',
    child,
    {'dx': dx, 'dy': dy},
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedAlign({
    required MpNode child,
    required Object x,
    required Object y,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedAlign',
    child,
    {'x': x, 'y': y},
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedPadding({
    required MpNode child,
    required Object padding,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedPadding',
    child,
    {'padding': padding},
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedPositioned({
    required MpNode child,
    required Object left,
    required Object top,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedPositioned',
    child,
    {'left': left, 'top': top},
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedContainer({
    required MpNode child,
    required Object width,
    required Object height,
    Object borderRadius = 0,
    required String color,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedContainer',
    child,
    {
      'width': width,
      'height': height,
      'borderRadius': borderRadius,
      'color': color,
    },
    durationMs,
    delayMs,
    curve,
  );
  static MpNode animatedSwitcher({
    required MpNode child,
    required Object value,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) => buildMotionNode(
    'animatedSwitcher',
    child,
    {'value': value},
    durationMs,
    delayMs,
    curve,
  );

  static MpNode animatedOpacity({
    required Object opacity,
    required MpNode child,
    int durationMs = 200,
  }) => buildAnimatedOpacityNode(
    opacity: opacity,
    child: child,
    durationMs: durationMs,
  );

  /// Animates changes in the size of [child], including conditional content.
  static MpNode animatedSize({required MpNode child, int durationMs = 200}) =>
      buildAnimatedSizeNode(child: child, durationMs: durationMs);

  /// Creates a small or medium section-level list.
  static MpNode listView({
    required List<MpNode> children,
    String direction = 'vertical',
    num? height,
    num spacing = 0,
    num? paddingAll,
    num? paddingHorizontal,
    num? paddingVertical,
    num? paddingLeft,
    num? paddingTop,
    num? paddingRight,
    num? paddingBottom,
  }) => buildListViewNode(
    children: children,
    direction: direction,
    height: height,
    spacing: spacing,
    paddingAll: paddingAll,
    paddingHorizontal: paddingHorizontal,
    paddingVertical: paddingVertical,
    paddingLeft: paddingLeft,
    paddingTop: paddingTop,
    paddingRight: paddingRight,
    paddingBottom: paddingBottom,
  );

  /// Repeats [itemTemplate] for every item resolved by [source].
  ///
  /// Set [itemKeyPath] to an item field with a unique string or integer ID to
  /// retain the item's widget state when the collection changes.
  static MpNode repeat({
    required String source,
    required MpNode itemTemplate,
    String? itemKeyPath,
    MpNode? empty,
    MpNode? separator,
    num spacing = 0,
    int limit = 100,
    String direction = 'vertical',
    num? height,
  }) => buildRepeatNode(
    source: source,
    itemTemplate: itemTemplate,
    itemKeyPath: itemKeyPath,
    empty: empty,
    separator: separator,
    spacing: spacing,
    limit: limit,
    direction: direction,
    height: height,
  );

  /// Alias for [repeat].
  static MpNode forEach({
    required String source,
    required MpNode itemTemplate,
    String? itemKeyPath,
    MpNode? empty,
    MpNode? separator,
    num spacing = 0,
    int limit = 100,
    String direction = 'vertical',
    num? height,
  }) => repeat(
    source: source,
    itemTemplate: itemTemplate,
    itemKeyPath: itemKeyPath,
    empty: empty,
    separator: separator,
    spacing: spacing,
    limit: limit,
    direction: direction,
    height: height,
  );

  /// Creates a state-controlled local search field.
  static MpNode searchField({
    required String stateKey,
    String label = 'Search',
    String? hint,
    String initialValue = '',
    int maxLength = 256,
    Duration debounce = const Duration(milliseconds: 300),
    MpAction? onChanged,
    MpAction? onSubmitted,
    bool showClearButton = true,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) => withPresentation(
    buildSearchFieldNode(
      stateKey: stateKey,
      label: label,
      hint: hint,
      initialValue: initialValue,
      maxLength: maxLength,
      debounce: debounce,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      showClearButton: showClearButton,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
    },
  );

  /// Creates a single-series ordinal line chart.
  static MpNode lineChart({
    required String source,
    required String valueField,
    String? labelField,
    num height = 220,
    num? minY,
    num? maxY,
    String unit = '',
    String color = '#F4C430',
    num strokeWidth = 3,
    bool curved = true,
    bool showPoints = true,
    bool showGrid = true,
    bool showArea = true,
    int maxPoints = 200,
    String? semanticLabel,
    MpNode? empty,
  }) => buildLineChartNode(
    source: source,
    valueField: valueField,
    labelField: labelField,
    height: height,
    minY: minY,
    maxY: maxY,
    unit: unit,
    color: color,
    strokeWidth: strokeWidth,
    curved: curved,
    showPoints: showPoints,
    showGrid: showGrid,
    showArea: showArea,
    maxPoints: maxPoints,
    semanticLabel: semanticLabel,
    empty: empty,
  );

  /// Creates a root pull-to-refresh viewport.
  static MpNode refreshIndicator({
    required MpAction action,
    required MpNode child,
    String? semanticsLabel,
  }) => buildRefreshIndicatorNode(
    action: action,
    child: child,
    semanticsLabel: semanticsLabel,
  );

  /// Insets [child] away from unsafe display areas.
  static MpNode safeArea({
    required MpNode child,
    bool left = true,
    bool top = true,
    bool right = true,
    bool bottom = true,
  }) => buildSafeAreaNode(
    child: child,
    left: left,
    top: top,
    right: right,
    bottom: bottom,
  );

  /// Creates a full-bleed screen root with explicit safe-area ownership.
  ///
  /// Use this as the screen root when the mini-program provides its own
  /// scrolling and spacing. Legacy roots retain the SDK's compatibility
  /// padding.
  static MpNode page({
    required MpNode child,
    String? backgroundColor,
    bool safeArea = true,
    MpResponsiveBreakpoints? breakpoints,
  }) => buildPageNode(
    child: child,
    backgroundColor: backgroundColor,
    safeArea: safeArea,
    breakpoints: breakpoints,
  );

  /// Selects a layout from the width available to this subtree.
  ///
  /// Missing medium and expanded variants fall back toward [compact]. Width
  /// thresholds come from the nearest Mp.page or the platform defaults.
  static MpNode responsive({
    required MpNode compact,
    MpNode? medium,
    MpNode? expanded,
  }) =>
      buildResponsiveNode(compact: compact, medium: medium, expanded: expanded);

  /// Centers content and prevents it from stretching excessively.
  static MpNode constrainedContent({
    required MpNode child,
    num maxWidth = 1200,
    num paddingHorizontal = 16,
  }) => buildConstrainedContentNode(
    child: child,
    maxWidth: maxWidth,
    paddingHorizontal: paddingHorizontal,
  );

  /// Creates a standalone Material-style app bar with custom content slots.
  ///
  /// Leading and action controls use existing Mp widgets and actions. No back
  /// or menu button is inserted automatically. Keep the bar outside scrolling
  /// content when it should stay fixed; the surrounding layout owns safe areas.
  static MpNode appBar({
    required MpNode title,
    MpNode? leading,
    List<MpNode> actions = const <MpNode>[],
    String? backgroundColor,
    String? foregroundColor,
    String? shadowColor,
    bool centerTitle = false,
    num height = 64,
    num leadingWidth = 56,
    num paddingHorizontal = 12,
    num spacing = 8,
    num elevation = 0,
  }) => buildAppBarNode(
    title: title,
    leading: leading,
    actions: actions,
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    shadowColor: shadowColor,
    centerTitle: centerTitle,
    height: height,
    leadingWidth: leadingWidth,
    paddingHorizontal: paddingHorizontal,
    spacing: spacing,
    elevation: elevation,
  );

  /// Creates a standalone Material 3 bottom navigation bar with 2–5 items.
  ///
  /// [selectedIndex] accepts a literal item index or a full binding. State
  /// bindings update only this bar. Item actions own selection changes; the
  /// bar does not navigate or write state automatically. The surrounding
  /// layout owns its position, safe areas, and section-content retention.
  static MpNode bottomNavigationBar({
    required List<MpBottomNavigationItem> items,
    Object selectedIndex = 0,
    String labelBehavior = 'alwaysShow',
    num height = 80,
    num elevation = 0,
    String? backgroundColor,
    String? indicatorColor,
    String? selectedItemColor,
    String? unselectedItemColor,
    MpNavigationStyle? style,
    MpNode? centerAction,
  }) => withPresentation(
    buildBottomNavigationBarNode(
      items: items,
      selectedIndex: selectedIndex,
      labelBehavior: labelBehavior,
      height: height,
      elevation: elevation,
      backgroundColor: backgroundColor,
      indicatorColor: indicatorColor,
      selectedItemColor: selectedItemColor,
      unselectedItemColor: unselectedItemColor,
    ),
    style: style,
    slots: {
      'centerAction': centerAction,
      for (var i = 0; i < items.length; i++) 'item$i': items[i].child,
      for (var i = 0; i < items.length; i++)
        'selected$i': items[i].selectedChild,
    },
  );

  /// Creates a themed tab selector. Selection and content are controlled by
  /// [selectedIndex] and each item's action.
  static MpNode tabBar({
    required List<MpTabItem> items,
    Object selectedIndex = 0,
    num height = 48,
    String? backgroundColor,
    String? indicatorColor,
    String? selectedItemColor,
    String? unselectedItemColor,
    MpNavigationStyle? style,
    MpNode? centerAction,
  }) => withPresentation(
    buildTabBarNode(
      items: items,
      selectedIndex: selectedIndex,
      height: height,
      backgroundColor: backgroundColor,
      indicatorColor: indicatorColor,
      selectedItemColor: selectedItemColor,
      unselectedItemColor: unselectedItemColor,
    ),
    style: style,
    slots: {
      'centerAction': centerAction,
      for (var i = 0; i < items.length; i++) 'item$i': items[i].child,
      for (var i = 0; i < items.length; i++)
        'selected$i': items[i].selectedChild,
    },
  );

  /// Shows or hides [child] while optionally preserving layout/state.
  static MpNode visibility({
    required MpNode child,
    bool visible = true,
    bool maintainSize = false,
    bool maintainState = false,
  }) => buildVisibilityNode(
    child: child,
    visible: visible,
    maintainSize: maintainSize,
    maintainState: maintainState,
  );

  /// Paints [child] with the provided opacity.
  static MpNode opacity({
    required MpNode child,
    num opacity = 1,
    bool alwaysIncludeSemantics = false,
  }) => buildOpacityNode(
    child: child,
    opacity: opacity,
    alwaysIncludeSemantics: alwaysIncludeSemantics,
  );

  /// Sizes [child] to a fixed width-to-height ratio.
  static MpNode aspectRatio({
    required MpNode child,
    required num aspectRatio,
  }) => buildAspectRatioNode(child: child, aspectRatio: aspectRatio);

  /// Overlays [children] in paint order.
  static MpNode stack({
    String fit = 'loose',
    required List<MpNode> children,
    String alignment = 'topLeft',
    bool clip = true,
  }) => buildStackNode(
    fit: fit,
    children: children,
    alignment: alignment,
    clip: clip,
  );

  /// Positions [child] when used directly inside Mp.stack.
  static MpNode positioned({
    required MpNode child,
    num? left,
    num? top,
    num? right,
    num? bottom,
    num? width,
    num? height,
  }) => buildPositionedNode(
    child: child,
    left: left,
    top: top,
    right: right,
    bottom: bottom,
    width: width,
    height: height,
  );

  /// Creates a horizontal divider.
  static MpNode divider({
    num thickness = 1,
    num spacing = 12,
    String color = '#E5E7EB',
  }) => buildDividerNode(thickness: thickness, spacing: spacing, color: color);

  /// Creates an icon from the Mp icon allowlist.
  static MpNode icon(
    String name, {
    num size = 20,
    String? color,
    String? semanticLabel,
  }) => buildIconNode(
    name,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Creates a tone-colored alert message.
  static MpNode alert({
    required String title,
    String? message,
    String tone = 'info',
    String? icon,
    MpNode? leading,
    MpNode? content,
    MpNode? actionChild,
  }) => withPresentation(
    buildAlertNode(title: title, message: message, tone: tone, icon: icon),
    slots: {'leading': leading, 'content': content, 'actionChild': actionChild},
  );

  /// Creates a circular avatar from an image URL, initials, or icon.
  static MpNode avatar({
    String? imageUrl,
    String? initials,
    String? icon,
    num size = 40,
    String? semanticLabel,
    MpNode? child,
    num? borderRadius,
  }) => withPresentation(
    buildAvatarNode(
      imageUrl: imageUrl,
      initials: child != null ? 'A' : initials,
      icon: icon,
      size: size,
      semanticLabel: semanticLabel,
    ),
    slots: {'child': child},
    options: {'customRadius': borderRadius},
  );

  /// Creates a fixed-column or width-adaptive grid.
  static MpNode grid({
    required List<MpNode> children,
    int? columns,
    num? minItemWidth,
    int? maxColumns,
    num spacing = 8,
    num? maxItemExtent,
    num? childAspectRatio,
    num? runSpacing,
  }) => withPresentation(
    buildGridNode(
      children: children,
      columns: maxItemExtent == null ? columns : null,
      minItemWidth: maxItemExtent ?? minItemWidth,
      maxColumns: maxColumns,
      spacing: spacing,
    ),
    options: {
      'maxItemExtent': maxItemExtent,
      'childAspectRatio': childAspectRatio,
      'runSpacing': runSpacing,
    },
  );

  /// Creates a wrapping layout for chips, badges, and compact content.
  static MpNode wrap({
    String direction = 'horizontal',
    MpMainAxisAlignment alignment = MpMainAxisAlignment.start,
    MpMainAxisAlignment runAlignment = MpMainAxisAlignment.start,
    String crossAxisAlignment = 'start',
    required List<MpNode> children,
    num spacing = 8,
    num runSpacing = 8,
  }) => buildWrapNode(
    direction: direction,
    alignment: alignment.name,
    runAlignment: runAlignment.name,
    crossAxisAlignment: crossAxisAlignment,
    children: children,
    spacing: spacing,
    runSpacing: runSpacing,
  );

  /// Creates a linear progress indicator.
  static MpNode progress({
    required num value,
    num max = 1,
    String? label,
    String tone = 'info',
    String? color,
    num? thickness,
    bool circular = false,
    num? size,
  }) => withPresentation(
    buildProgressNode(value: value, max: max, label: label, tone: tone),
    options: {
      'progressColor': color,
      'thickness': thickness,
      if (circular) 'circular': true,
      'size': size,
    },
  );

  /// Creates an empty-state placeholder with an optional action.
  static MpNode emptyState({
    required String title,
    String? message,
    String icon = 'info',
    String? actionLabel,
    MpAction? action,
    MpNode? illustration,
    MpNode? content,
    MpNode? actionChild,
  }) => withPresentation(
    buildEmptyStateNode(
      title: title,
      message: message,
      icon: icon,
      actionLabel: actionLabel,
      action: action,
    ),
    slots: {
      'illustration': illustration,
      'content': content,
      'actionChild': actionChild,
    },
  );

  /// Creates an async image node.
  static MpNode image({
    required String src,
    MpImageSource source = MpImageSource.auto,
    double? width,
    double? height,
    MpImageFit fit = MpImageFit.cover,
    MpImageSize? medium,
    MpImageSize? expanded,
    double? aspectRatio,
    String? thumbnailSrc,
    MpImageAlignment alignment = MpImageAlignment.center,
    double? borderRadius,
    double opacity = 1,
    MpNode? placeholder,
    MpNode? error,
    String? semanticLabel,
    Map<String, String>? headers,
    bool cache = true,
    String? cacheKey,
    Duration fadeInDuration = const Duration(milliseconds: 200),
    String? alt,
  }) => buildImageNode(
    src: src,
    source: source,
    width: width,
    height: height,
    fit: fit,
    medium: medium,
    expanded: expanded,
    aspectRatio: aspectRatio,
    thumbnailSrc: thumbnailSrc,
    alignment: alignment,
    borderRadius: borderRadius,
    opacity: opacity,
    placeholder: placeholder,
    error: error,
    semanticLabel: semanticLabel,
    headers: headers,
    cache: cache,
    cacheKey: cacheKey,
    fadeInDuration: fadeInDuration,
    alt: alt,
  );

  /// Creates an inline host-controlled video surface.
  static MpNode videoView({
    required String playerId,
    required MpVideoSource source,
    String? poster,
    MpImageSource posterSource = MpImageSource.auto,
    bool controls = true,
    bool autoplay = false,
    bool loop = false,
    bool muted = false,
    double volume = 1,
    double speed = 1,
    String cacheMode = 'streaming',
    double aspectRatio = 16 / 9,
    MpImageFit fit = MpImageFit.contain,
    String? statusState,
    String? errorState,
    MpAction? onReady,
    MpAction? onEnded,
    MpAction? onError,
    String semanticLabel = 'Video player',
  }) => buildVideoViewNode(
    playerId: playerId,
    source: source,
    poster: poster,
    posterSource: posterSource,
    controls: controls,
    autoplay: autoplay,
    loop: loop,
    muted: muted,
    volume: volume,
    speed: speed,
    cacheMode: cacheMode,
    aspectRatio: aspectRatio,
    fit: fit,
    statusState: statusState,
    errorState: errorState,
    onReady: onReady,
    onEnded: onEnded,
    onError: onError,
    semanticLabel: semanticLabel,
  );

  /// Creates a simple card container.
  static MpNode card({
    required MpNode child,
    num? paddingAll,
    num? borderRadius,
    String? backgroundColor,
    MpCardStyle? style,
    MpNode? header,
    MpNode? footer,
  }) => withPresentation(
    buildCardNode(
      child: child,
      paddingAll: paddingAll,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
    ),
    style: style,
    slots: {"header": header, "footer": footer},
  );

  /// Creates a single-line text input controlled by the SDK form state.
  static MpNode textInput({
    required String name,
    required String label,
    String? hint,
    String? initialValue,
    bool required = false,
    int? minLength,
    int? maxLength,
    bool obscureText = false,
    String keyboardType = 'text',
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
    String? textInputAction,
  }) => withPresentation(
    buildTextInputNode(
      name: name,
      label: label,
      hint: hint,
      initialValue: initialValue,
      required: required,
      minLength: minLength,
      maxLength: maxLength,
      obscureText: obscureText,
      keyboardType: keyboardType,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
      if (textInputAction != null) 'fieldAction': textInputAction,
    },
  );

  /// Creates a live-state-controlled single or multiline text field.
  static MpNode stateTextField({
    required String stateKey,
    String? label,
    String? hint,
    String initialValue = '',
    int maxLength = 4096,
    int minLines = 1,
    int maxLines = 1,
    String keyboardType = 'text',
    String textInputAction = 'done',
    bool autofocus = false,
    Duration debounce = Duration.zero,
    MpAction? onChanged,
    MpAction? onSubmitted,
    String? textColor,
    String? hintColor,
    String? cursorColor,
    String? backgroundColor,
    String? borderColor,
    String? focusedBorderColor,
    num? borderWidth,
    num? borderRadius,
    num? fontSize,
    num? paddingHorizontal,
    num? paddingVertical,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) => withPresentation(
    buildStateTextFieldNode(
      stateKey: stateKey,
      label: label,
      hint: hint,
      initialValue: initialValue,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofocus: autofocus,
      debounce: debounce,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textColor: textColor,
      hintColor: hintColor,
      cursorColor: cursorColor,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      focusedBorderColor: focusedBorderColor,
      borderWidth: borderWidth,
      borderRadius: borderRadius,
      fontSize: fontSize,
      paddingHorizontal: paddingHorizontal,
      paddingVertical: paddingVertical,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
    },
  );

  /// Creates a state-driven backend search input for typeahead results.
  static MpNode searchInput({
    required String stateKey,
    required String targetState,
    required String endpoint,
    String? requestId,
    String queryParam = 'q',
    String limitParam = 'limit',
    String method = 'GET',
    Map<String, Object?> body = const <String, Object?>{},
    String label = 'Search',
    String? hint,
    String? initialValue,
    int minLength = 2,
    int limit = 20,
    Duration debounce = const Duration(milliseconds: 300),
    String? statusState,
    String? errorState,
    bool clearResultsBelowMinLength = true,
    int? cacheTtlSeconds,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) => withPresentation(
    buildBackendSearchInputNode(
      stateKey: stateKey,
      targetState: targetState,
      endpoint: endpoint,
      requestId: requestId,
      queryParam: queryParam,
      limitParam: limitParam,
      method: method,
      body: body,
      label: label,
      hint: hint,
      initialValue: initialValue,
      minLength: minLength,
      limit: limit,
      debounce: debounce,
      statusState: statusState,
      errorState: errorState,
      clearResultsBelowMinLength: clearResultsBelowMinLength,
      cacheTtlSeconds: cacheTtlSeconds,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
    },
  );

  /// Creates a multi-line text input controlled by the SDK form state.
  static MpNode textArea({
    required String name,
    required String label,
    String? hint,
    String? initialValue,
    bool required = false,
    int? minLength,
    int? maxLength,
    int minLines = 3,
    int maxLines = 6,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
    String? textInputAction,
  }) => withPresentation(
    buildTextAreaNode(
      name: name,
      label: label,
      hint: hint,
      initialValue: initialValue,
      required: required,
      minLength: minLength,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
      if (textInputAction != null) 'fieldAction': textInputAction,
    },
  );

  /// Creates a select menu controlled by the SDK form state.
  static MpNode dropdown({
    required String name,
    required String label,
    required List<MpOption> options,
    String? hint,
    String? initialValue,
    bool required = false,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
    List<MpNode>? optionChildren,
  }) => withPresentation(
    buildDropdownNode(
      name: name,
      label: label,
      options: options,
      hint: hint,
      initialValue: initialValue,
      required: required,
    ),
    style: decoration,
    slots: {
      ...?decoration?.slots,
      if (optionChildren != null)
        for (var i = 0; i < optionChildren.length; i++)
          'option$i': optionChildren[i],
    },
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
    },
  );

  /// Creates a boolean checkbox controlled by the SDK form state.
  static MpNode checkbox({
    required String name,
    required String label,
    bool initialValue = false,
    bool requiredTrue = false,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) => withPresentation(
    buildCheckboxNode(
      name: name,
      label: label,
      initialValue: initialValue,
      requiredTrue: requiredTrue,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
    },
  );

  /// Creates a radio option group controlled by the SDK form state.
  static MpNode radioGroup({
    required String name,
    required String label,
    required List<MpOption> options,
    String? initialValue,
    bool required = false,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) => withPresentation(
    buildRadioGroupNode(
      name: name,
      label: label,
      options: options,
      initialValue: initialValue,
      required: required,
    ),
    style: decoration,
    slots: {...?decoration?.slots},
    options: {
      if (enabled != true) 'fieldEnabled': enabled,
      if (readOnly != false) 'readOnly': readOnly,
    },
  );

  /// Creates an SDK-owned form scope.
  static MpNode form({String id = 'form', required List<MpNode> children}) =>
      buildFormNode(id: id, children: children);

  /// Creates a submit button for the nearest Mp form.
  static MpNode formSubmit({
    required String label,
    required String endpoint,
    String? requestId,
    String method = 'POST',
    Map<String, Object?> body = const <String, Object?>{},
    int? cacheTtlSeconds,
    MpAction? onSuccess,
    MpAction? onError,
  }) => buildFormSubmitNode(
    label: label,
    endpoint: endpoint,
    requestId: requestId,
    method: method,
    body: body,
    cacheTtlSeconds: cacheTtlSeconds,
    onSuccess: onSuccess,
    onError: onError,
  );

  /// Creates the primary button style.
  static MpNode primaryButton({
    required String label,
    required MpAction action,
    Object enabled = true,
  }) => buildPrimaryButtonNode(label: label, action: action, enabled: enabled);

  /// Creates the secondary button style.
  static MpNode secondaryButton({
    required String label,
    required MpAction action,
    Object enabled = true,
  }) =>
      buildSecondaryButtonNode(label: label, action: action, enabled: enabled);

  /// Makes an arbitrary child dispatch an action when tapped.
  static MpNode tap({
    required String semanticLabel,
    required MpAction action,
    required MpNode child,
  }) =>
      buildTapNode(semanticLabel: semanticLabel, action: action, child: child);

  /// Creates a styled command button.
  static MpNode button({
    String? label,
    MpNode? child,
    MpNode? loadingChild,
    MpNode? disabledChild,
    String? semanticLabel,
    Object loading = false,
    bool preventDuplicate = true,
    MpButtonStyle? style,
    required MpAction action,
    Object enabled = true,
    num height = 56,
    String? backgroundColor,
    String? foregroundColor,
    String? borderColor,
    num? borderWidth,
    num? borderRadius,
    num? fontSize,
    String? fontWeight,
  }) => buildButtonNode(
    label: label,
    child: child,
    loadingChild: loadingChild,
    disabledChild: disabledChild,
    loading: loading,
    preventDuplicate: preventDuplicate,
    semanticLabel: semanticLabel,
    style: style,
    action: action,
    enabled: enabled,
    height: height,
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    borderColor: borderColor,
    borderWidth: borderWidth,
    borderRadius: borderRadius,
    fontSize: fontSize,
    fontWeight: fontWeight,
  );

  /// Creates a tappable icon command with a semantic label.
  static MpNode iconButton(
    Object name, {
    required String semanticLabel,
    required MpAction action,
    num size = 48,
    num iconSize = 24,
    String? color,
    String backgroundColor = '#00000000',
    String borderColor = '#00000000',
    num borderWidth = 0,
    num borderRadius = 24,
    MpButtonStyle? style,
  }) => name is MpNode
      ? buildButtonNode(
          label: null,
          child: name,
          semanticLabel: semanticLabel,
          action: action,
          enabled: true,
          height: size,
          style: style,
          backgroundColor: backgroundColor,
          foregroundColor: color,
          borderColor: borderColor,
          borderWidth: borderWidth,
          borderRadius: borderRadius,
          fontSize: null,
          fontWeight: null,
        )
      : buildIconButtonNode(
          name: name as String,
          semanticLabel: semanticLabel,
          action: action,
          size: size,
          iconSize: iconSize,
          color: color,
          backgroundColor: backgroundColor,
          borderColor: borderColor,
          borderWidth: borderWidth,
          borderRadius: borderRadius,
        );

  /// Creates a compact list row.
  static MpNode listTile({
    required Object title,
    Object? subtitle,
    String? leadingIcon,
    String? trailingIcon,
    String? badge,
    MpAction? action,
    MpNode? leading,
    MpNode? trailing,
  }) => withPresentation(
    buildListTileNode(
      title: title is MpNode ? 'Custom' : title as String,
      subtitle: subtitle is MpNode ? null : subtitle as String?,
      leadingIcon: leadingIcon,
      trailingIcon: trailingIcon,
      badge: badge,
      action: action,
    ),
    slots: {
      'leading': leading,
      'trailing': trailing,
      'title': title is MpNode ? title : null,
      'subtitle': subtitle is MpNode ? subtitle : null,
    },
  );

  /// Creates a small status or filter chip.
  static MpNode chip({
    required String label,
    String tone = 'neutral',
    String? leadingIcon,
    MpAction? action,
    MpNode? child,
    MpNode? selectedChild,
    MpNode? leading,
    MpNode? trailing,
    Object selected = false,
  }) => withPresentation(
    buildChipNode(
      label: label,
      tone: tone,
      leadingIcon: leadingIcon,
      action: action,
    ),
    slots: {
      'child': child,
      'leading': leading,
      'trailing': trailing,
      'selectedChild': selectedChild,
    },
    options: {if (selected != false) 'selected': selected},
  );

  /// Creates a small status badge.
  static MpNode badge({
    required String label,
    String tone = 'info',
    MpNode? child,
    MpNode? anchor,
    String position = "topRight",
  }) => withPresentation(
    buildBadgeNode(label: label, tone: tone),
    slots: {'child': child, 'anchor': anchor},
    options: {if (anchor != null) 'badgePosition': position},
  );

  /// Creates a titled section with an optional action.
  static MpNode section({
    required String title,
    String? subtitle,
    required MpNode child,
    String? actionLabel,
    MpAction? action,
  }) => buildSectionNode(
    title: title,
    subtitle: subtitle,
    child: child,
    actionLabel: actionLabel,
    action: action,
  );

  /// Creates an auth state builder.
  static MpNode authBuilder({
    MpNode? loading,
    MpNode? signedOut,
    MpNode? signedIn,
    MpNode? error,
  }) => buildAuthBuilderNode(
    loading: loading,
    signedOut: signedOut,
    signedIn: signedIn,
    error: error,
  );

  /// Creates a Publisher API data builder.
  static MpNode backendBuilder({
    required String requestId,
    required String endpoint,
    String method = 'GET',
    Map<String, Object?> body = const <String, Object?>{},
    int? cacheTtlSeconds,
    bool forceRefresh = false,
    MpNode? loading,
    MpNode? error,
    MpNode? empty,
    MpNode? child,
    MpNode? itemTemplate,
    String? itemsPath,
    String? itemKeyPath,
  }) => buildBackendBuilderNode(
    requestId: requestId,
    endpoint: endpoint,
    method: method,
    body: body,
    cacheTtlSeconds: cacheTtlSeconds,
    forceRefresh: forceRefresh,
    loading: loading,
    error: error,
    empty: empty,
    child: child,
    itemTemplate: itemTemplate,
    itemsPath: itemsPath,
    itemKeyPath: itemKeyPath,
  );

  /// Creates a paged Publisher API data builder.
  static MpNode pagedBackendBuilder({
    required String requestId,
    required String endpoint,
    required MpNode itemTemplate,
    String? itemKeyPath,
    int limit = 20,
    String? initialCursor,
    String cursorParam = 'cursor',
    String limitParam = 'limit',
    String itemsPath = 'items',
    String nextCursorPath = 'nextCursor',
    String hasMorePath = 'hasMore',
    int? cacheTtlSeconds,
    bool forceRefresh = false,
    MpNode? loading,
    MpNode? loadingMore,
    MpNode? error,
    MpNode? empty,
    MpNode? end,
    MpNode? loadMore,
  }) => buildPagedBackendBuilderNode(
    requestId: requestId,
    endpoint: endpoint,
    itemTemplate: itemTemplate,
    itemKeyPath: itemKeyPath,
    limit: limit,
    initialCursor: initialCursor,
    cursorParam: cursorParam,
    limitParam: limitParam,
    itemsPath: itemsPath,
    nextCursorPath: nextCursorPath,
    hasMorePath: hasMorePath,
    cacheTtlSeconds: cacheTtlSeconds,
    forceRefresh: forceRefresh,
    loading: loading,
    loadingMore: loadingMore,
    error: error,
    empty: empty,
    end: end,
    loadMore: loadMore,
  );

  /// Rebuilds [child] when any declared state key changes.
  static MpNode stateBuilder({
    required List<String> keys,
    required MpNode child,
  }) => buildStateBuilderNode(keys: keys, child: child);

  /// Selects one of two node trees from a boolean literal or full binding.
  static MpNode condition({
    required Object condition,
    required MpNode whenTrue,
    MpNode? whenFalse,
  }) => buildConditionNode(
    condition: condition,
    whenTrue: whenTrue,
    whenFalse: whenFalse,
  );

  /// Runs [actions] once for each mounted instance before showing [child].
  static MpNode initialize({
    required List<MpAction> actions,
    required MpNode child,
    MpNode? loading,
    MpNode? error,
    String? statusState,
    String? errorState,
    int retry = 0,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) => buildInitializeNode(
    actions: actions,
    child: child,
    loading: loading,
    error: error,
    statusState: statusState,
    errorState: errorState,
    retry: retry,
    retryDelay: retryDelay,
  );

  /// Owns a state prefix and optionally removes it when the subtree disposes.
  static MpNode stateScope({
    required String prefix,
    required MpNode child,
    bool clearOnDispose = true,
  }) => buildStateScopeNode(
    prefix: prefix,
    child: child,
    clearOnDispose: clearOnDispose,
  );

  /// Defines reusable actions for [child] and its descendants.
  static MpNode actionScope({
    required Map<String, MpAction> actions,
    required MpNode child,
  }) => buildActionScopeNode(actions: actions, child: child);

  /// Creates a toast/snackbar-style UI feedback action.
  static MpAction toast({required String message, int durationMs = 2400}) =>
      buildToastAction(message: message, durationMs: durationMs);
}
