import 'features/state/application.dart';
import 'core/mp_action.dart';
import 'core/mp_node.dart';
import 'features/auth/auth_nodes.dart';
import 'features/backend/backend_nodes.dart';
import 'features/backend/search.dart';
import 'features/charts/chart_nodes.dart';
import 'features/collections/collection_nodes.dart';
import 'features/collections/scroll_section_nodes.dart';

import 'features/content/display_nodes.dart';
import 'package:mini_program_contracts/runtime_compatibility.dart';
import 'features/content/image_models.dart';
import 'features/content/image_nodes.dart';
import 'features/content/text_nodes.dart';
import 'features/shared/design_models.dart';
import 'features/controls/button_nodes.dart';
import 'features/controls/component_styles.dart';
import 'features/controls/bottom_navigation_bar_nodes.dart';
import 'features/controls/list_tile_nodes.dart';
import 'features/controls/selection_nodes.dart';

import 'features/forms/form_models.dart';
import 'features/forms/form_nodes.dart';
import 'features/layout/app_bar_nodes.dart';
import 'features/layout/canvas_nodes.dart';
import 'features/layout/layout_nodes.dart';
import 'features/layout/motion_nodes.dart';
import 'features/layout/interaction_nodes.dart';
import 'features/layout/decoration_models.dart';
import 'features/layout/responsive_models.dart';
import 'features/lifecycle/lifecycle_nodes.dart';
import 'features/media_playback/media_sources.dart';
import 'features/media_playback/video.dart';
import 'features/theme/theme_nodes.dart';

export 'features/bluetooth/bluetooth_actions.dart' show MpBluetooth;
export 'features/nfc/nfc_actions.dart' show MpNfc;
export 'features/maps/maps_actions.dart'
    show MpMaps, MpMapCoordinateSystem, MpMapTravelMode;
export 'features/date_time/date_time_nodes.dart' show MpDateTime;
export 'features/overlays/overlay_actions.dart'
    show MpDrawer, MpSheet, MpDialog;
export 'features/system/system_actions.dart'
    show MpClipboard, MpVibration, MpVibrationEffect, MpPhone;
export 'features/auth/auth_actions.dart' show MpAuth;
export 'features/backend/backend_actions.dart' show MpBackend;
export 'features/realtime/realtime_actions.dart' show MpRealtime;
export 'features/backend/search.dart' show MpSearch;
export 'features/cache/cache_actions.dart' show MpCache, MpCacheBucketActions;
export 'features/camera/camera_actions.dart' show MpCamera;
export 'features/gallery/gallery_actions.dart' show MpGallery;
export 'features/microphone/microphone_actions.dart' show MpMicrophone;

export 'features/controls/component_styles.dart';
export 'features/layout/motion_nodes.dart' show MpCurve;
export 'features/controls/floating_action_button_nodes.dart'
    show MpFloatingActionButton;
export 'features/controls/bottom_navigation_bar_nodes.dart'
    show MpBottomNavigationItem, MpTabItem;
export 'features/layout/decoration_models.dart';
export 'features/layout/canvas_nodes.dart' show MpCanvasPoint, MpDraw;
export 'features/data/data_actions.dart' show MpData;
export 'features/display/display_nodes.dart' show MpDisplay;
export 'features/forms/form_models.dart' show MpOption;
export 'features/lifecycle/timer_nodes.dart' show MpTimer;
export 'features/location/location_actions.dart' show MpLocation;
export 'features/layout/responsive_models.dart' show MpResponsiveBreakpoints;
export 'features/file/file_actions.dart' show MpFile;
export 'features/flashlight/flashlight_actions.dart' show MpFlashlight;
export 'features/qr/qr.dart' show MpQr;
export 'features/share/share_actions.dart' show MpShare;
export 'features/math/math_actions.dart' show MpMath;
export 'features/media/media_actions.dart' show MpMedia;
export 'features/media_playback/audio_actions.dart' show MpAudio;
export 'features/media_playback/media_sources.dart'
    show MpAudioSource, MpVideoSource;
export 'features/media_playback/video.dart' show MpVideo;
export 'features/shared/design_models.dart';
export 'features/navigation/navigation_actions.dart' show MpNavigation;
export 'features/navigation/router_actions.dart' show MpRouter;
export 'features/state/state_actions.dart' show MpState;

/// Creates a vertical layout.
final class MpColumn extends MpNode {
  MpColumn({
    required List<MpWidget> children,
    MpMainAxisAlignment? mainAxisAlignment,
    MpCrossAxisAlignment? crossAxisAlignment,
    MpMainAxisSize? mainAxisSize,
    Object? spacing,
    String? textDirection,
    String? verticalDirection,
  }) : super.from(
         buildFlexNode(
           direction: 'vertical',
           children: children.map(MpContext.resolve).toList(growable: false),
           mainAxisAlignment: mainAxisAlignment,
           crossAxisAlignment: crossAxisAlignment,
           mainAxisSize: mainAxisSize,
           spacing: spacing,
           textDirection: textDirection,
           verticalDirection: verticalDirection,
         ),
       );
}

/// Creates a row widget.
final class MpRow extends MpNode {
  MpRow({
    required List<MpWidget> children,
    MpMainAxisAlignment? mainAxisAlignment,
    MpCrossAxisAlignment? crossAxisAlignment,
    MpMainAxisSize? mainAxisSize,
    Object? spacing,
    String? textDirection,
    String? verticalDirection,
  }) : super.from(
         buildFlexNode(
           direction: 'horizontal',
           children: children.map(MpContext.resolve).toList(growable: false),
           mainAxisAlignment: mainAxisAlignment,
           crossAxisAlignment: crossAxisAlignment,
           mainAxisSize: mainAxisSize,
           spacing: spacing,
           textDirection: textDirection,
           verticalDirection: verticalDirection,
         ),
       );
}

/// Creates a flex widget.
final class MpFlex extends MpNode {
  MpFlex({
    required String direction,
    required List<MpWidget> children,
    MpMainAxisAlignment? mainAxisAlignment,
    MpCrossAxisAlignment? crossAxisAlignment,
    MpMainAxisSize? mainAxisSize,
    Object? spacing,
    String? textDirection,
    String? verticalDirection,
  }) : super.from(
         buildFlexNode(
           direction: direction,
           children: children.map(MpContext.resolve).toList(growable: false),
           mainAxisAlignment: mainAxisAlignment,
           crossAxisAlignment: crossAxisAlignment,
           mainAxisSize: mainAxisSize,
           spacing: spacing,
           textDirection: textDirection,
           verticalDirection: verticalDirection,
         ),
       );
}

/// Creates a constrainedBox widget.
final class MpConstrainedBox extends MpNode {
  MpConstrainedBox({
    required MpWidget child,
    required MpConstraints constraints,
  }) : super.from(
         buildDesignBox('constrainedBox', child.toNode(MpContext.current), {
           'constraints': constraints,
         }),
       );
}

/// Creates a fractionallySizedBox widget.
final class MpFractionallySizedBox extends MpNode {
  MpFractionallySizedBox({
    required MpWidget child,
    num? widthFactor,
    num? heightFactor,
    String alignment = 'center',
  }) : super.from(
         buildDesignBox(
           'fractionallySizedBox',
           child.toNode(MpContext.current),
           {
             'alignment': alignment,
             if (widthFactor != null) 'widthFactor': widthFactor,
             if (heightFactor != null) 'heightFactor': heightFactor,
           },
         ),
       );
}

/// Creates a fittedBox widget.
final class MpFittedBox extends MpNode {
  MpFittedBox({
    required MpWidget child,
    String fit = 'contain',
    String alignment = 'center',
    bool clip = false,
  }) : super.from(
         buildDesignBox('fittedBox', child.toNode(MpContext.current), {
           'fit': fit,
           'alignment': alignment,
           'clip': clip,
         }),
       );
}

/// Creates a clipRect widget.
final class MpClipRect extends MpNode {
  MpClipRect({required MpWidget child})
    : super.from(
        buildDesignBox('clipRect', child.toNode(MpContext.current), {}),
      );
}

/// Creates a clipOval widget.
final class MpClipOval extends MpNode {
  MpClipOval({required MpWidget child})
    : super.from(
        buildDesignBox('clipOval', child.toNode(MpContext.current), {}),
      );
}

/// Creates a clipRRect widget.
final class MpClipRRect extends MpNode {
  MpClipRRect({required MpWidget child, required MpBorderRadius borderRadius})
    : super.from(
        buildDesignBox('clipRRect', child.toNode(MpContext.current), {
          'borderRadius': borderRadius,
        }),
      );
}

/// Creates a expand widget.
final class MpExpand extends MpNode {
  MpExpand({MpWidget? child})
    : super.from(
        buildDesignBox('expand', child?.toNode(MpContext.current), {}),
      );
}

/// Creates a shrink widget.
final class MpShrink extends MpNode {
  MpShrink({MpWidget? child})
    : super.from(
        buildDesignBox('shrink', child?.toNode(MpContext.current), {}),
      );
}

/// Creates a square widget.
final class MpSquare extends MpNode {
  MpSquare({MpWidget? child, required num dimension})
    : super.from(
        buildDesignBox('square', child?.toNode(MpContext.current), {
          'dimension': dimension,
        }),
      );
}

/// Creates body text.
final class MpText extends MpNode {
  MpText(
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
    num? fontSize,
    String? color,
    MpFontWeight weight = MpFontWeight.regular,
    MpTextAlign align = MpTextAlign.start,
    int? maxLines,
    MpTextOverflow overflow = MpTextOverflow.clip,
    bool softWrap = true,
    num? lineHeight,
    MpTextDirection textDirection = MpTextDirection.auto,
    String? locale,
    String? variant,
  }) : super.from(
         buildTextNode(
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
           size: fontSize,
           color: color,
           weight: weight.name,
           align: align.name,
           maxLines: maxLines,
           overflow: overflow.name,
           softWrap: softWrap,
           lineHeight: lineHeight,
           textDirection: textDirection.name,
           locale: locale,
           variant: variant,
         ),
       );
  MpText.bind(
    MpSelector<Object?> selector, {
    MpTextStyle? style,
    MpTextAlign align = MpTextAlign.start,
    MpTextOverflow overflow = MpTextOverflow.clip,
    double? fontSize,
    int? maxLines,
  }) : this(
         selector.bind(),
         style: style,
         align: align,
         overflow: overflow,
         fontSize: fontSize,
         maxLines: maxLines,
       );
}

/// Creates mixed styled inline text.
final class MpRichText extends MpNode {
  MpRichText({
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
    MpTextOverflow overflow = MpTextOverflow.clip,
    bool softWrap = true,
    String? locale,
    String? variant,
    required List<MpInlineSpan> spans,
    MpTextAlign align = MpTextAlign.start,
    MpTextDirection textDirection = MpTextDirection.auto,
  }) : super.from(
         buildRichTextNode(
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
           overflow: overflow.name,
           softWrap: softWrap,
           locale: locale,
           variant: variant,
           spans: spans,
           align: align.name,
           textDirection: textDirection.name,
         ),
       );
}

/// Creates a paragraph with inline LaTeX delimited by `\(...\)`.
final class MpMathText extends MpNode {
  MpMathText(
    String data, {
    num? fontSize,
    String? color,
    MpFontWeight weight = MpFontWeight.regular,
    MpTextAlign align = MpTextAlign.start,
    num? lineHeight,
    String? variant,
  }) : super.from(
         buildMathNode(
           data,
           display: false,
           size: fontSize,
           color: color,
           weight: weight.name,
           align: align.name,
           lineHeight: lineHeight,
           variant: variant,
         ),
       );
}

/// Creates a standalone, display-style LaTeX formula.
final class MpFormula extends MpNode {
  MpFormula(
    String data, {
    num? fontSize,
    String? color,
    MpFontWeight weight = MpFontWeight.regular,
    MpTextAlign align = MpTextAlign.center,
    String? variant,
  }) : super.from(
         buildMathNode(
           data,
           display: true,
           size: fontSize,
           color: color,
           weight: weight.name,
           align: align.name,
           variant: variant,
         ),
       );
}

/// Creates heading text.
final class MpHeading extends MpNode {
  MpHeading(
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
    num? fontSize,
    String? color,
    MpFontWeight weight = MpFontWeight.bold,
    MpTextAlign align = MpTextAlign.start,
    int? maxLines,
    MpTextOverflow overflow = MpTextOverflow.clip,
    bool softWrap = true,
    num? lineHeight,
    MpTextDirection textDirection = MpTextDirection.auto,
    String? locale,
    String? variant,
  }) : super.from(
         buildTextNode(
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
           size: fontSize,
           color: color,
           weight: weight.name,
           align: align.name,
           maxLines: maxLines,
           overflow: overflow.name,
           softWrap: softWrap,
           lineHeight: lineHeight,
           textDirection: textDirection.name,
           locale: locale,
           variant: variant,
         ),
       );
}

/// Applies lightweight theme tokens to [child].
final class MpTheme extends MpNode {
  MpTheme({
    MpThemeData? data,
    required MpWidget child,
    Map<String, String>? colors,
    Map<String, Map<String, Object?>>? typography,
    Map<String, num>? spacing,
    Map<String, num>? radii,
  }) : super.from(
         buildThemeNode(
           data: data,
           child: child.toNode(MpContext.current),
           colors: colors,
           typography: typography,
           spacing: spacing,
           radii: radii,
         ),
       );
}

/// Creates fixed empty space.
final class MpSizedBox extends MpNode {
  MpSizedBox({num? width, num? height})
    : super.from(buildSizedBoxNode(width: width, height: height));
}

/// Creates padding around [child].
final class MpPadding extends MpNode {
  MpPadding({
    required MpWidget child,
    num? all,
    num? horizontal,
    num? vertical,
    num? left,
    num? top,
    num? right,
    num? bottom,
  }) : super.from(
         buildPaddingNode(
           child: child.toNode(MpContext.current),
           all: all,
           horizontal: horizontal,
           vertical: vertical,
           left: left,
           top: top,
           right: right,
           bottom: bottom,
         ),
       );
}

/// Aligns [child] within the available space.
final class MpAlign extends MpNode {
  MpAlign({required MpWidget child, String alignment = 'center'})
    : super.from(
        buildAlignNode(
          child: child.toNode(MpContext.current),
          alignment: alignment,
        ),
      );
}

/// Centers [child] within the available space.
final class MpCenter extends MpNode {
  MpCenter({required MpWidget child})
    : super.from(buildCenterNode(child: child.toNode(MpContext.current)));
}

/// Creates flexible empty space inside Mp row or column.
final class MpSpacer extends MpNode {
  MpSpacer({int flex = 1}) : super.from(buildSpacerNode(flex: flex));
}

/// Expands [child] inside a bounded Mp row or column.
final class MpExpanded extends MpNode {
  MpExpanded({required MpWidget child, int flex = 1})
    : super.from(
        buildExpandedNode(child: child.toNode(MpContext.current), flex: flex),
      );
}

/// Sizes [child] flexibly inside a bounded Mp row or column.
final class MpFlexible extends MpNode {
  MpFlexible({required MpWidget child, int flex = 1, String fit = 'loose'})
    : super.from(
        buildFlexibleNode(
          child: child.toNode(MpContext.current),
          flex: flex,
          fit: fit,
        ),
      );
}

/// Creates a styled container around [child].
final class MpContainer extends MpNode {
  MpContainer({
    MpInsets? padding,
    MpInsets? margin,
    MpDecoration? decoration,
    MpConstraints? constraints,
    String? alignment,
    required MpWidget child,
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
  }) : super.from(
         buildContainerNode(
           padding: padding,
           margin: margin,
           decoration: decoration,
           constraints: constraints,
           alignment: alignment,
           child: child.toNode(MpContext.current),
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
         ),
       );
}

/// Creates a nested or section-level scroll view.
final class MpScrollView extends MpNode {
  MpScrollView({
    String direction = 'vertical',
    bool reverse = false,
    bool scrollable = true,
    required MpWidget child,
    num? paddingAll,
    num? paddingHorizontal,
    num? paddingVertical,
    num? paddingLeft,
    num? paddingTop,
    num? paddingRight,
    num? paddingBottom,
  }) : super.from(
         buildScrollViewNode(
           direction: direction,
           reverse: reverse,
           scrollable: scrollable,
           child: child.toNode(MpContext.current),
           paddingAll: paddingAll,
           paddingHorizontal: paddingHorizontal,
           paddingVertical: paddingVertical,
           paddingLeft: paddingLeft,
           paddingTop: paddingTop,
           paddingRight: paddingRight,
           paddingBottom: paddingBottom,
         ),
       );
}

/// Combines banners, pinned headers and lazy sections in one viewport.
///
/// Use a distinct [scrollKey] for each viewport on a screen.
final class MpScrollSections extends MpNode {
  MpScrollSections({
    required String scrollKey,
    required List<MpWidget> sections,
  }) : super.from(
         buildScrollSectionsNode(
           scrollKey: scrollKey,
           sections: sections.map(MpContext.resolve).toList(growable: false),
         ),
       );
}

/// Pins a header to the top of its owning [scrollSections] viewport.
final class MpPinnedHeader extends MpNode {
  MpPinnedHeader({required MpWidget child})
    : super.from(buildPinnedHeaderNode(child: child.toNode(MpContext.current)));
}

/// Builds only the items near the viewport from a list binding.
final class MpSliverList extends MpNode {
  MpSliverList({
    required String source,
    required MpWidget itemTemplate,
    String? itemKeyPath,
    MpWidget? empty,
    int limit = 100,
    num spacing = 0,
  }) : super.from(
         buildSliverCollectionNode(
           source: source,
           itemTemplate: itemTemplate.toNode(MpContext.current),
           itemKeyPath: itemKeyPath,
           empty: empty?.toNode(MpContext.current),
           limit: limit,
           spacing: spacing,
         ),
       );
}

/// Builds a lazy grid with a fixed number of columns and row height.
final class MpSliverGrid extends MpNode {
  MpSliverGrid({
    required String source,
    required MpWidget itemTemplate,
    required num itemExtent,
    int columns = 2,
    String? itemKeyPath,
    MpWidget? empty,
    int limit = 100,
    num spacing = 8,
  }) : super.from(
         buildSliverCollectionNode(
           source: source,
           itemTemplate: itemTemplate.toNode(MpContext.current),
           itemKeyPath: itemKeyPath,
           empty: empty?.toNode(MpContext.current),
           limit: limit,
           spacing: spacing,
           columns: columns,
           itemExtent: itemExtent,
         ),
       );
}

/// Adds long press, swipe, or drag actions to a component.
///
/// The child can bind to `{{gesture.delta}}` while dragging. A qualifying
/// swipe takes precedence over [onDragEnd].
final class MpGesture extends MpNode {
  MpGesture({
    required MpWidget child,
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
  }) : super.from(
         buildGestureNode(
           child: child.toNode(MpContext.current),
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
         ),
       );
}

/// Translates, scales and rotates a child at paint time.
///
/// Numeric values may be full bindings. The layout size stays the same.
final class MpTransform extends MpNode {
  MpTransform({
    required MpWidget child,
    Object translateX = 0,
    Object translateY = 0,
    Object scale = 1,
    Object rotationDegrees = 0,
    String alignment = 'center',
  }) : super.from(
         buildTransformNode(
           child: child.toNode(MpContext.current),
           translateX: translateX,
           translateY: translateY,
           scale: scale,
           rotationDegrees: rotationDegrees,
           alignment: alignment,
         ),
       );
}

/// Draws commands in a coordinate space scaled to the available width.
final class MpCanvas extends MpNode {
  MpCanvas({
    required List<MpDraw> commands,
    num viewWidth = 100,
    num viewHeight = 100,
    num? width,
    String? semanticLabel,
    String? semanticValue,
  }) : super.from(
         buildCanvasNode(
           commands: commands,
           viewWidth: viewWidth,
           viewHeight: viewHeight,
           width: width,
           semanticLabel: semanticLabel,
           semanticValue: semanticValue,
         ),
       );
}

/// Fades to a number between 0 and 1 or a full binding to that number.
/// At zero opacity, the child keeps its space and cannot receive input.
final class MpAnimatedScale extends MpNode {
  MpAnimatedScale({
    required MpWidget child,
    required Object scale,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedScale',
           child.toNode(MpContext.current),
           {'scale': scale},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedRotation widget.
final class MpAnimatedRotation extends MpNode {
  MpAnimatedRotation({
    required MpWidget child,
    required Object turns,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedRotation',
           child.toNode(MpContext.current),
           {'turns': turns},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedSlide widget.
final class MpAnimatedSlide extends MpNode {
  MpAnimatedSlide({
    required MpWidget child,
    required Object dx,
    Object dy = 0,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedSlide',
           child.toNode(MpContext.current),
           {'dx': dx, 'dy': dy},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedAlign widget.
final class MpAnimatedAlign extends MpNode {
  MpAnimatedAlign({
    required MpWidget child,
    required Object x,
    required Object y,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedAlign',
           child.toNode(MpContext.current),
           {'x': x, 'y': y},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedPadding widget.
final class MpAnimatedPadding extends MpNode {
  MpAnimatedPadding({
    required MpWidget child,
    required Object padding,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedPadding',
           child.toNode(MpContext.current),
           {'padding': padding},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedPositioned widget.
final class MpAnimatedPositioned extends MpNode {
  MpAnimatedPositioned({
    required MpWidget child,
    required Object left,
    required Object top,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedPositioned',
           child.toNode(MpContext.current),
           {'left': left, 'top': top},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedContainer widget.
final class MpAnimatedContainer extends MpNode {
  MpAnimatedContainer({
    required MpWidget child,
    required Object width,
    required Object height,
    Object borderRadius = 0,
    required String color,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedContainer',
           child.toNode(MpContext.current),
           {
             'width': width,
             'height': height,
             'borderRadius': borderRadius,
             'color': color,
           },
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedSwitcher widget.
final class MpAnimatedSwitcher extends MpNode {
  MpAnimatedSwitcher({
    required MpWidget child,
    required Object value,
    int durationMs = 200,
    int delayMs = 0,
    MpCurve curve = MpCurve.easeInOut,
  }) : super.from(
         buildMotionNode(
           'animatedSwitcher',
           child.toNode(MpContext.current),
           {'value': value},
           durationMs,
           delayMs,
           curve,
         ),
       );
}

/// Creates a animatedOpacity widget.
final class MpAnimatedOpacity extends MpNode {
  MpAnimatedOpacity({
    required Object opacity,
    required MpWidget child,
    int durationMs = 200,
  }) : super.from(
         buildAnimatedOpacityNode(
           opacity: opacity,
           child: child.toNode(MpContext.current),
           durationMs: durationMs,
         ),
       );
}

/// Animates changes in the size of [child], including conditional content.
final class MpAnimatedSize extends MpNode {
  MpAnimatedSize({required MpWidget child, int durationMs = 200})
    : super.from(
        buildAnimatedSizeNode(
          child: child.toNode(MpContext.current),
          durationMs: durationMs,
        ),
      );
}

/// Creates a small or medium section-level list.
final class MpListView extends MpNode {
  MpListView({
    required List<MpWidget> children,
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
  }) : super.from(
         buildListViewNode(
           children: children.map(MpContext.resolve).toList(growable: false),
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
         ),
       );
}

/// Repeats [itemTemplate] for every item resolved by [source].
///
/// Set [itemKeyPath] to an item field with a unique string or integer ID to
/// retain the item's widget state when the collection changes.
final class MpRepeat extends MpNode {
  MpRepeat({
    required String source,
    required MpWidget itemTemplate,
    String? itemKeyPath,
    MpWidget? empty,
    MpWidget? separator,
    num spacing = 0,
    int limit = 100,
    String direction = 'vertical',
    num? height,
  }) : super.from(
         buildRepeatNode(
           source: source,
           itemTemplate: itemTemplate.toNode(MpContext.current),
           itemKeyPath: itemKeyPath,
           empty: empty?.toNode(MpContext.current),
           separator: separator?.toNode(MpContext.current),
           spacing: spacing,
           limit: limit,
           direction: direction,
           height: height,
         ),
       );
}

/// Alias for [repeat].
final class MpForEach extends MpNode {
  MpForEach({
    required String source,
    required MpWidget itemTemplate,
    String? itemKeyPath,
    MpWidget? empty,
    MpWidget? separator,
    num spacing = 0,
    int limit = 100,
    String direction = 'vertical',
    num? height,
  }) : super.from(
         MpRepeat(
           source: source,
           itemTemplate: itemTemplate.toNode(MpContext.current),
           itemKeyPath: itemKeyPath,
           empty: empty?.toNode(MpContext.current),
           separator: separator?.toNode(MpContext.current),
           spacing: spacing,
           limit: limit,
           direction: direction,
           height: height,
         ),
       );
}

/// Creates a state-controlled local search field.
final class MpSearchField extends MpNode {
  MpSearchField({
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
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates a single-series ordinal line chart.
final class MpLineChart extends MpNode {
  MpLineChart({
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
    MpWidget? empty,
  }) : super.from(
         buildLineChartNode(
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
           empty: empty?.toNode(MpContext.current),
         ),
       );
}

/// Creates a root pull-to-refresh viewport.
final class MpRefreshIndicator extends MpNode {
  MpRefreshIndicator({
    required MpAction action,
    required MpWidget child,
    String? semanticsLabel,
  }) : super.from(
         buildRefreshIndicatorNode(
           action: action,
           child: child.toNode(MpContext.current),
           semanticsLabel: semanticsLabel,
         ),
       );
}

/// Insets [child] away from unsafe display areas.
final class MpSafeArea extends MpNode {
  MpSafeArea({
    required MpWidget child,
    bool left = true,
    bool top = true,
    bool right = true,
    bool bottom = true,
  }) : super.from(
         buildSafeAreaNode(
           child: child.toNode(MpContext.current),
           left: left,
           top: top,
           right: right,
           bottom: bottom,
         ),
       );
}

/// Creates a full-bleed screen root with explicit safe-area ownership.
///
/// Use this as the screen root when the mini-program provides its own
/// scrolling and spacing. Legacy roots retain the SDK's compatibility
/// padding.
final class MpPage extends MpNode {
  MpPage({
    required MpWidget child,
    String? backgroundColor,
    bool safeArea = true,
    MpResponsiveBreakpoints? breakpoints,
  }) : super.from(
         buildPageNode(
           child: child.toNode(MpContext.current),
           backgroundColor: backgroundColor,
           safeArea: safeArea,
           breakpoints: breakpoints,
         ),
       );
}

/// Selects a layout from the width available to this subtree.
///
/// Missing medium and expanded variants fall back toward [compact]. Width
/// thresholds come from the nearest MpPage or the platform defaults.
final class MpResponsive extends MpNode {
  MpResponsive({
    required MpWidget compact,
    MpWidget? medium,
    MpWidget? expanded,
  }) : super.from(
         buildResponsiveNode(
           compact: compact.toNode(MpContext.current),
           medium: medium?.toNode(MpContext.current),
           expanded: expanded?.toNode(MpContext.current),
         ),
       );
}

/// Centers content and prevents it from stretching excessively.
final class MpConstrainedContent extends MpNode {
  MpConstrainedContent({
    required MpWidget child,
    num maxWidth = 1200,
    num paddingHorizontal = 16,
  }) : super.from(
         buildConstrainedContentNode(
           child: child.toNode(MpContext.current),
           maxWidth: maxWidth,
           paddingHorizontal: paddingHorizontal,
         ),
       );
}

/// Creates a standalone Material-style app bar with custom content slots.
///
/// Leading and action controls use existing Mp widgets and actions. No back
/// or menu button is inserted automatically. Keep the bar outside scrolling
/// content when it should stay fixed; the surrounding layout owns safe areas.
final class MpAppBar extends MpNode {
  MpAppBar({
    required MpWidget title,
    MpWidget? leading,
    List<MpWidget> actions = const <MpWidget>[],
    String? backgroundColor,
    String? foregroundColor,
    String? shadowColor,
    bool centerTitle = false,
    num height = 64,
    num leadingWidth = 56,
    num paddingHorizontal = 12,
    num spacing = 8,
    num elevation = 0,
  }) : super.from(
         buildAppBarNode(
           title: title.toNode(MpContext.current),
           leading: leading?.toNode(MpContext.current),
           actions: actions.map(MpContext.resolve).toList(growable: false),
           backgroundColor: backgroundColor,
           foregroundColor: foregroundColor,
           shadowColor: shadowColor,
           centerTitle: centerTitle,
           height: height,
           leadingWidth: leadingWidth,
           paddingHorizontal: paddingHorizontal,
           spacing: spacing,
           elevation: elevation,
         ),
       );
}

/// Creates a standalone Material 3 bottom navigation bar with 2–5 items.
///
/// [selectedIndex] accepts a literal item index or a full binding. State
/// bindings update only this bar. Item actions own selection changes; the
/// bar does not navigate or write state automatically. The surrounding
/// layout owns its position, safe areas, and section-content retention.
final class MpBottomNavigationBar extends MpNode {
  MpBottomNavigationBar({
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
    MpWidget? centerAction,
  }) : super.from(
         withPresentation(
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
             'centerAction': centerAction?.toNode(MpContext.current),
             for (var i = 0; i < items.length; i++)
               'item$i': items[i].child?.toNode(MpContext.current),
             for (var i = 0; i < items.length; i++)
               'selected$i': items[i].selectedChild?.toNode(MpContext.current),
           },
         ),
       );
}

/// Creates a themed tab selector. Selection and content are controlled by
/// [selectedIndex] and each item's action.
final class MpTabBar extends MpNode {
  MpTabBar({
    required List<MpTabItem> items,
    Object selectedIndex = 0,
    num height = 48,
    String? backgroundColor,
    String? indicatorColor,
    String? selectedItemColor,
    String? unselectedItemColor,
    MpNavigationStyle? style,
    MpWidget? centerAction,
  }) : super.from(
         withPresentation(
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
             'centerAction': centerAction?.toNode(MpContext.current),
             for (var i = 0; i < items.length; i++)
               'item$i': items[i].child?.toNode(MpContext.current),
             for (var i = 0; i < items.length; i++)
               'selected$i': items[i].selectedChild?.toNode(MpContext.current),
           },
         ),
       );
}

/// Shows or hides [child] while optionally preserving layout/state.
final class MpVisibility extends MpNode {
  MpVisibility({
    required MpWidget child,
    bool visible = true,
    bool maintainSize = false,
    bool maintainState = false,
  }) : super.from(
         buildVisibilityNode(
           child: child.toNode(MpContext.current),
           visible: visible,
           maintainSize: maintainSize,
           maintainState: maintainState,
         ),
       );
}

/// Paints [child] with the provided opacity.
final class MpOpacity extends MpNode {
  MpOpacity({
    required MpWidget child,
    num opacity = 1,
    bool alwaysIncludeSemantics = false,
  }) : super.from(
         buildOpacityNode(
           child: child.toNode(MpContext.current),
           opacity: opacity,
           alwaysIncludeSemantics: alwaysIncludeSemantics,
         ),
       );
}

/// Sizes [child] to a fixed width-to-height ratio.
final class MpAspectRatio extends MpNode {
  MpAspectRatio({required MpWidget child, required num aspectRatio})
    : super.from(
        buildAspectRatioNode(
          child: child.toNode(MpContext.current),
          aspectRatio: aspectRatio,
        ),
      );
}

/// Overlays [children] in paint order.
final class MpStack extends MpNode {
  MpStack({
    String fit = 'loose',
    required List<MpWidget> children,
    String alignment = 'topLeft',
    bool clip = true,
  }) : super.from(
         buildStackNode(
           fit: fit,
           children: children.map(MpContext.resolve).toList(growable: false),
           alignment: alignment,
           clip: clip,
         ),
       );
}

/// Positions [child] when used directly inside MpStack.
final class MpPositioned extends MpNode {
  MpPositioned({
    required MpWidget child,
    num? left,
    num? top,
    num? right,
    num? bottom,
    num? width,
    num? height,
  }) : super.from(
         buildPositionedNode(
           child: child.toNode(MpContext.current),
           left: left,
           top: top,
           right: right,
           bottom: bottom,
           width: width,
           height: height,
         ),
       );
}

/// Creates a horizontal divider.
final class MpDivider extends MpNode {
  MpDivider({num thickness = 1, num spacing = 12, String color = '#E5E7EB'})
    : super.from(
        buildDividerNode(thickness: thickness, spacing: spacing, color: color),
      );
}

/// Creates an icon from the Mp icon allowlist.
final class MpIcon extends MpNode {
  MpIcon(String name, {num size = 20, String? color, String? semanticLabel})
    : super.from(
        buildIconNode(
          name,
          size: size,
          color: color,
          semanticLabel: semanticLabel,
        ),
      );
}

/// Creates a tone-colored alert message.
final class MpAlert extends MpNode {
  MpAlert({
    required String title,
    String? message,
    String tone = 'info',
    String? icon,
    MpWidget? leading,
    MpWidget? content,
    MpWidget? actionChild,
  }) : super.from(
         withPresentation(
           buildAlertNode(
             title: title,
             message: message,
             tone: tone,
             icon: icon,
           ),
           slots: {
             'leading': leading?.toNode(MpContext.current),
             'content': content?.toNode(MpContext.current),
             'actionChild': actionChild?.toNode(MpContext.current),
           },
         ),
       );
}

/// Creates a circular avatar from an image URL, initials, or icon.
final class MpAvatar extends MpNode {
  MpAvatar({
    String? imageUrl,
    String? initials,
    String? icon,
    num size = 40,
    String? semanticLabel,
    MpWidget? child,
    num? borderRadius,
  }) : super.from(
         withPresentation(
           buildAvatarNode(
             imageUrl: imageUrl,
             initials: child != null ? 'A' : initials,
             icon: icon,
             size: size,
             semanticLabel: semanticLabel,
           ),
           slots: {'child': child?.toNode(MpContext.current)},
           options: {'customRadius': borderRadius},
         ),
       );
}

/// Creates a fixed-column or width-adaptive grid.
final class MpGrid extends MpNode {
  MpGrid({
    required List<MpWidget> children,
    int? columns,
    num? minItemWidth,
    int? maxColumns,
    num spacing = 8,
    num? maxItemExtent,
    num? childAspectRatio,
    num? runSpacing,
  }) : super.from(
         withPresentation(
           buildGridNode(
             children: children.map(MpContext.resolve).toList(growable: false),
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
         ),
       );
}

/// Creates a wrapping layout for chips, badges, and compact content.
final class MpWrap extends MpNode {
  MpWrap({
    String direction = 'horizontal',
    MpMainAxisAlignment alignment = MpMainAxisAlignment.start,
    MpMainAxisAlignment runAlignment = MpMainAxisAlignment.start,
    String crossAxisAlignment = 'start',
    required List<MpWidget> children,
    num spacing = 8,
    num runSpacing = 8,
  }) : super.from(
         buildWrapNode(
           direction: direction,
           alignment: alignment.name,
           runAlignment: runAlignment.name,
           crossAxisAlignment: crossAxisAlignment,
           children: children.map(MpContext.resolve).toList(growable: false),
           spacing: spacing,
           runSpacing: runSpacing,
         ),
       );
}

/// Creates a linear progress indicator.
final class MpProgress extends MpNode {
  MpProgress({
    required num value,
    num max = 1,
    String? label,
    String tone = 'info',
    String? color,
    num? thickness,
    bool circular = false,
    num? size,
  }) : super.from(
         withPresentation(
           buildProgressNode(value: value, max: max, label: label, tone: tone),
           options: {
             'progressColor': color,
             'thickness': thickness,
             if (circular) 'circular': true,
             'size': size,
           },
         ),
       );
}

/// Creates an empty-state placeholder with an optional action.
final class MpEmptyState extends MpNode {
  MpEmptyState({
    required String title,
    String? message,
    String icon = 'info',
    String? actionLabel,
    MpAction? action,
    MpWidget? illustration,
    MpWidget? content,
    MpWidget? actionChild,
  }) : super.from(
         withPresentation(
           buildEmptyStateNode(
             title: title,
             message: message,
             icon: icon,
             actionLabel: actionLabel,
             action: action,
           ),
           slots: {
             'illustration': illustration?.toNode(MpContext.current),
             'content': content?.toNode(MpContext.current),
             'actionChild': actionChild?.toNode(MpContext.current),
           },
         ),
       );
}

/// Build-time choice for hosts with older runtime targets.
final class MpCompatible extends MpNode {
  MpCompatible({
    required MpRuntimeFeature feature,
    required MpWidget child,
    required MpWidget fallback,
  }) : super(
         'compatible',
         props: {'feature': feature.id},
         children: [MpContext.resolve(child), MpContext.resolve(fallback)],
       );
}

/// Displays the preferred file relative to the versioned artifact assets/ directory.
final class MpResponsiveImage extends MpNode {
  MpResponsiveImage({
    required Map<MpImageVariant, String> variants,
    required MpImageVariant preferred,
    double? width,
    double? height,
    MpImageFit fit = MpImageFit.cover,
    MpImageSize? medium,
    MpImageSize? expanded,
    double? aspectRatio,
    MpImageAlignment alignment = MpImageAlignment.center,
    double? borderRadius,
    double opacity = 1,
    MpWidget? placeholder,
    MpWidget? error,
    String? semanticLabel,
    bool cache = true,
    Duration fadeInDuration = const Duration(milliseconds: 200),
    String? alt,
  }) : super.from(
         buildImageNode(
           src: preferredImagePath(variants, preferred),
           source: MpImageSource.asset,
           variants: variants,
           preferred: preferred,
           width: width,
           height: height,
           fit: fit,
           medium: medium,
           expanded: expanded,
           aspectRatio: aspectRatio,
           alignment: alignment,
           borderRadius: borderRadius,
           opacity: opacity,
           placeholder: placeholder?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
           semanticLabel: semanticLabel,
           cache: cache,
           fadeInDuration: fadeInDuration,
           alt: alt,
         ),
       );

  /// Requests build-time variants from an original under assets/ using images.yaml.
  MpResponsiveImage.asset(
    String original, {
    required MpImageVariant preferred,
    double? width,
    double? height,
    MpImageFit fit = MpImageFit.cover,
    MpImageSize? medium,
    MpImageSize? expanded,
    double? aspectRatio,
    MpImageAlignment alignment = MpImageAlignment.center,
    double? borderRadius,
    double opacity = 1,
    MpWidget? placeholder,
    MpWidget? error,
    String? semanticLabel,
    bool cache = true,
    Duration fadeInDuration = const Duration(milliseconds: 200),
    String? alt,
  }) : super.from(
         buildImageNode(
           src: original,
           source: MpImageSource.asset,
           variants: {preferred: original},
           resizeAsset: true,
           preferred: preferred,
           width: width,
           height: height,
           fit: fit,
           medium: medium,
           expanded: expanded,
           aspectRatio: aspectRatio,
           alignment: alignment,
           borderRadius: borderRadius,
           opacity: opacity,
           placeholder: placeholder?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
           semanticLabel: semanticLabel,
           cache: cache,
           fadeInDuration: fadeInDuration,
           alt: alt,
         ),
       );
}

/// Creates an async image node.
final class MpImage extends MpNode {
  MpImage({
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
    MpWidget? placeholder,
    MpWidget? error,
    String? semanticLabel,
    Map<String, String>? headers,
    bool cache = true,
    String? cacheKey,
    Duration fadeInDuration = const Duration(milliseconds: 200),
    String? alt,
  }) : super.from(
         buildImageNode(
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
           placeholder: placeholder?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
           semanticLabel: semanticLabel,
           headers: headers,
           cache: cache,
           cacheKey: cacheKey,
           fadeInDuration: fadeInDuration,
           alt: alt,
         ),
       );
  MpImage.network(
    String src, {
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
    MpWidget? placeholder,
    MpWidget? error,
    String? semanticLabel,
    Map<String, String>? headers,
    bool cache = true,
    String? cacheKey,
    Duration fadeInDuration = const Duration(milliseconds: 200),
    String? alt,
  }) : this(
         src: src,
         source: MpImageSource.network,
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
  MpImage.asset(
    String src, {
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
    MpWidget? placeholder,
    MpWidget? error,
    String? semanticLabel,
    Map<String, String>? headers,
    bool cache = true,
    String? cacheKey,
    Duration fadeInDuration = const Duration(milliseconds: 200),
    String? alt,
  }) : this(
         src: src,
         source: MpImageSource.asset,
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
}

/// Creates an inline host-controlled video surface.
final class MpVideoView extends MpNode {
  MpVideoView({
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
  }) : super.from(
         buildVideoViewNode(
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
         ),
       );
}

/// Creates a simple card container.
final class MpCard extends MpNode {
  MpCard({
    required MpWidget child,
    num? paddingAll,
    num? borderRadius,
    String? backgroundColor,
    MpCardStyle? style,
    MpWidget? header,
    MpWidget? footer,
  }) : super.from(
         withPresentation(
           buildCardNode(
             child: child.toNode(MpContext.current),
             paddingAll: paddingAll,
             borderRadius: borderRadius,
             backgroundColor: backgroundColor,
           ),
           style: style,
           slots: {
             'header': header?.toNode(MpContext.current),
             'footer': footer?.toNode(MpContext.current),
           },
         ),
       );
}

/// Creates a single-line text input controlled by the SDK form state.
final class MpTextInput extends MpNode {
  MpTextInput({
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
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates a live-state-controlled single or multiline text field.
final class MpStateTextField extends MpNode {
  MpStateTextField({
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
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates a state-driven backend search input for typeahead results.
final class MpSearchInput extends MpNode {
  MpSearchInput({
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
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates a multi-line text input controlled by the SDK form state.
final class MpTextArea extends MpNode {
  MpTextArea({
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
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates a select menu controlled by the SDK form state.
final class MpDropdown extends MpNode {
  MpDropdown({
    required String name,
    required String label,
    required List<MpOption> options,
    String? hint,
    String? initialValue,
    bool required = false,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
    List<MpWidget>? optionChildren,
  }) : super.from(
         withPresentation(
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
                 'option$i': MpContext.resolve(optionChildren[i]),
           },
           options: {
             if (enabled != true) 'fieldEnabled': enabled,
             if (readOnly != false) 'readOnly': readOnly,
           },
         ),
       );
}

/// Creates a boolean checkbox controlled by the SDK form state.
final class MpCheckbox extends MpNode {
  MpCheckbox({
    required String name,
    required String label,
    bool initialValue = false,
    bool requiredTrue = false,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates a radio option group controlled by the SDK form state.
final class MpRadioGroup extends MpNode {
  MpRadioGroup({
    required String name,
    required String label,
    required List<MpOption> options,
    String? initialValue,
    bool required = false,
    MpInputDecoration? decoration,
    Object enabled = true,
    Object readOnly = false,
  }) : super.from(
         withPresentation(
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
         ),
       );
}

/// Creates an SDK-owned form scope.
final class MpForm extends MpNode {
  MpForm({String id = 'form', required List<MpWidget> children})
    : super.from(
        buildFormNode(
          id: id,
          children: children.map(MpContext.resolve).toList(growable: false),
        ),
      );
}

/// Creates a submit button for the nearest Mp form.
final class MpFormSubmit extends MpNode {
  MpFormSubmit({
    required String label,
    required String endpoint,
    String? requestId,
    String method = 'POST',
    Map<String, Object?> body = const <String, Object?>{},
    int? cacheTtlSeconds,
    MpAction? onSuccess,
    MpAction? onError,
  }) : super.from(
         buildFormSubmitNode(
           label: label,
           endpoint: endpoint,
           requestId: requestId,
           method: method,
           body: body,
           cacheTtlSeconds: cacheTtlSeconds,
           onSuccess: onSuccess,
           onError: onError,
         ),
       );
}

/// Creates the primary button style.
final class MpPrimaryButton extends MpNode {
  MpPrimaryButton({
    required String label,
    required MpAction onPressed,
    Object enabled = true,
  }) : super.from(
         buildPrimaryButtonNode(
           label: label,
           action: onPressed,
           enabled: enabled,
         ),
       );
}

/// Creates the secondary button style.
final class MpSecondaryButton extends MpNode {
  MpSecondaryButton({
    required String label,
    required MpAction onPressed,
    Object enabled = true,
  }) : super.from(
         buildSecondaryButtonNode(
           label: label,
           action: onPressed,
           enabled: enabled,
         ),
       );
}

/// Makes an arbitrary child dispatch an action when tapped.
final class MpTap extends MpNode {
  MpTap({
    required String semanticLabel,
    required MpAction action,
    required MpWidget child,
  }) : super.from(
         buildTapNode(
           semanticLabel: semanticLabel,
           action: action,
           child: child.toNode(MpContext.current),
         ),
       );
}

/// Creates a styled command button.
final class MpButton extends MpNode {
  MpButton({
    String? label,
    MpWidget? child,
    MpWidget? loadingChild,
    MpWidget? disabledChild,
    String? semanticLabel,
    Object loading = false,
    bool preventDuplicate = true,
    MpButtonStyle? style,
    required MpAction onPressed,
    MpSelector<bool>? enabledWhen,
    Object enabled = true,
    num height = 56,
    String? backgroundColor,
    String? foregroundColor,
    String? borderColor,
    num? borderWidth,
    num? borderRadius,
    num? fontSize,
    String? fontWeight,
  }) : super.from(
         buildButtonNode(
           label: label,
           child: child?.toNode(MpContext.current),
           loadingChild: loadingChild?.toNode(MpContext.current),
           disabledChild: disabledChild?.toNode(MpContext.current),
           loading: loading,
           preventDuplicate: preventDuplicate,
           semanticLabel: semanticLabel,
           style: style,
           action: onPressed,
           enabled: enabled == false ? false : enabledWhen?.bind() ?? enabled,
           height: height,
           backgroundColor: backgroundColor,
           foregroundColor: foregroundColor,
           borderColor: borderColor,
           borderWidth: borderWidth,
           borderRadius: borderRadius,
           fontSize: fontSize,
           fontWeight: fontWeight,
         ),
       );
}

/// Creates a tappable icon command with a semantic label.
final class MpIconButton extends MpNode {
  MpIconButton(
    Object name, {
    required String semanticLabel,
    required MpAction onPressed,
    num size = 48,
    num iconSize = 24,
    String? color,
    String backgroundColor = '#00000000',
    String borderColor = '#00000000',
    num borderWidth = 0,
    num borderRadius = 24,
    MpButtonStyle? style,
  }) : super.from(
         name is MpWidget
             ? buildButtonNode(
                 label: null,
                 child: MpContext.resolve(name),
                 semanticLabel: semanticLabel,
                 action: onPressed,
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
                 action: onPressed,
                 size: size,
                 iconSize: iconSize,
                 color: color,
                 backgroundColor: backgroundColor,
                 borderColor: borderColor,
                 borderWidth: borderWidth,
                 borderRadius: borderRadius,
               ),
       );
}

/// Creates a compact list row.
final class MpListTile extends MpNode {
  MpListTile({
    required Object title,
    Object? subtitle,
    String? leadingIcon,
    String? trailingIcon,
    String? badge,
    MpAction? action,
    MpWidget? leading,
    MpWidget? trailing,
  }) : super.from(
         withPresentation(
           buildListTileNode(
             title: title is MpWidget ? 'Custom' : title as String,
             subtitle: subtitle is MpWidget ? null : subtitle as String?,
             leadingIcon: leadingIcon,
             trailingIcon: trailingIcon,
             badge: badge,
             action: action,
           ),
           slots: {
             'leading': leading?.toNode(MpContext.current),
             'trailing': trailing?.toNode(MpContext.current),
             'title': title is MpWidget ? MpContext.resolve(title) : null,
             'subtitle': subtitle is MpWidget
                 ? MpContext.resolve(subtitle)
                 : null,
           },
         ),
       );
}

/// Creates a small status or filter chip.
final class MpChip extends MpNode {
  MpChip({
    required String label,
    String tone = 'neutral',
    String? leadingIcon,
    MpAction? action,
    MpWidget? child,
    MpWidget? selectedChild,
    MpWidget? leading,
    MpWidget? trailing,
    Object selected = false,
  }) : super.from(
         withPresentation(
           buildChipNode(
             label: label,
             tone: tone,
             leadingIcon: leadingIcon,
             action: action,
           ),
           slots: {
             'child': child?.toNode(MpContext.current),
             'leading': leading?.toNode(MpContext.current),
             'trailing': trailing?.toNode(MpContext.current),
             'selectedChild': selectedChild?.toNode(MpContext.current),
           },
           options: {if (selected != false) 'selected': selected},
         ),
       );
}

/// Creates a small status badge.
final class MpBadge extends MpNode {
  MpBadge({
    required String label,
    String tone = 'info',
    MpWidget? child,
    MpWidget? anchor,
    String position = "topRight",
  }) : super.from(
         withPresentation(
           buildBadgeNode(label: label, tone: tone),
           slots: {
             'child': child?.toNode(MpContext.current),
             'anchor': anchor?.toNode(MpContext.current),
           },
           options: {if (anchor != null) 'badgePosition': position},
         ),
       );
}

/// Creates a titled section with an optional action.
final class MpSection extends MpNode {
  MpSection({
    required String title,
    String? subtitle,
    required MpWidget child,
    String? actionLabel,
    MpAction? action,
  }) : super.from(
         buildSectionNode(
           title: title,
           subtitle: subtitle,
           child: child.toNode(MpContext.current),
           actionLabel: actionLabel,
           action: action,
         ),
       );
}

/// Creates an auth state builder.
final class MpAuthBuilder extends MpNode {
  MpAuthBuilder({
    MpWidget? loading,
    MpWidget? signedOut,
    MpWidget? signedIn,
    MpWidget? error,
  }) : super.from(
         buildAuthBuilderNode(
           loading: loading?.toNode(MpContext.current),
           signedOut: signedOut?.toNode(MpContext.current),
           signedIn: signedIn?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
         ),
       );
}

/// Creates a Publisher API data builder.
final class MpBackendBuilder extends MpNode {
  MpBackendBuilder({
    required String requestId,
    required String endpoint,
    String method = 'GET',
    Map<String, Object?> body = const <String, Object?>{},
    int? cacheTtlSeconds,
    bool forceRefresh = false,
    MpWidget? loading,
    MpWidget? error,
    MpWidget? empty,
    MpWidget? child,
    MpWidget? itemTemplate,
    String? itemsPath,
    String? itemKeyPath,
  }) : super.from(
         buildBackendBuilderNode(
           requestId: requestId,
           endpoint: endpoint,
           method: method,
           body: body,
           cacheTtlSeconds: cacheTtlSeconds,
           forceRefresh: forceRefresh,
           loading: loading?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
           empty: empty?.toNode(MpContext.current),
           child: child?.toNode(MpContext.current),
           itemTemplate: itemTemplate?.toNode(MpContext.current),
           itemsPath: itemsPath,
           itemKeyPath: itemKeyPath,
         ),
       );
}

/// Creates a paged Publisher API data builder.
final class MpPagedBackendBuilder extends MpNode {
  MpPagedBackendBuilder({
    required String requestId,
    required String endpoint,
    required MpWidget itemTemplate,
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
    MpWidget? loading,
    MpWidget? loadingMore,
    MpWidget? error,
    MpWidget? empty,
    MpWidget? end,
    MpWidget? loadMore,
  }) : super.from(
         buildPagedBackendBuilderNode(
           requestId: requestId,
           endpoint: endpoint,
           itemTemplate: itemTemplate.toNode(MpContext.current),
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
           loading: loading?.toNode(MpContext.current),
           loadingMore: loadingMore?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
           empty: empty?.toNode(MpContext.current),
           end: end?.toNode(MpContext.current),
           loadMore: loadMore?.toNode(MpContext.current),
         ),
       );
}

/// Rebuilds [child] when any declared state key changes.
final class MpStateBuilder extends MpNode {
  MpStateBuilder({required List<String> keys, required MpWidget child})
    : super.from(
        buildStateBuilderNode(
          keys: keys,
          child: child.toNode(MpContext.current),
        ),
      );
}

/// Selects one of two node trees from a boolean literal or full binding.
final class MpCondition extends MpNode {
  MpCondition({
    required Object condition,
    required MpWidget whenTrue,
    MpWidget? whenFalse,
  }) : super.from(
         buildConditionNode(
           condition: condition,
           whenTrue: whenTrue.toNode(MpContext.current),
           whenFalse: whenFalse?.toNode(MpContext.current),
         ),
       );
}

/// Runs [actions] once for each mounted instance before showing [child].
final class MpInitialize extends MpNode {
  MpInitialize({
    required List<MpAction> actions,
    required MpWidget child,
    MpWidget? loading,
    MpWidget? error,
    String? statusState,
    String? errorState,
    int retry = 0,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) : super.from(
         buildInitializeNode(
           actions: actions,
           child: child.toNode(MpContext.current),
           loading: loading?.toNode(MpContext.current),
           error: error?.toNode(MpContext.current),
           statusState: statusState,
           errorState: errorState,
           retry: retry,
           retryDelay: retryDelay,
         ),
       );
}

/// Owns a state prefix and optionally removes it when the subtree disposes.
final class MpStateScope extends MpNode {
  MpStateScope({
    required String prefix,
    required MpWidget child,
    bool clearOnDispose = true,
  }) : super.from(
         buildStateScopeNode(
           prefix: prefix,
           child: child.toNode(MpContext.current),
           clearOnDispose: clearOnDispose,
         ),
       );
}

/// Defines reusable actions for [child] and its descendants.
final class MpActionScope extends MpNode {
  MpActionScope({
    required Map<String, MpAction> actions,
    required MpWidget child,
  }) : super.from(
         buildActionScopeNode(
           actions: actions,
           child: child.toNode(MpContext.current),
         ),
       );
}
