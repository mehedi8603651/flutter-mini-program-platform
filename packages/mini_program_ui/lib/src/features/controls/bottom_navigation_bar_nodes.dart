import '../../core/mp_action.dart';
import '../../core/mp_json.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';

/// One destination in a standalone bottom navigation bar.
final class MpBottomNavigationItem implements MpJsonEncodable {
  const MpBottomNavigationItem({
    required this.icon,
    required this.label,
    required this.action,
    this.selectedIcon,
    this.enabled = true,
    this.child,
    this.selectedChild,
  });

  /// Supported icon name. Icons are literal, never bindings.
  final String icon;

  /// Visible and accessible label; supports existing text bindings.
  final String label;

  /// Existing action to run on selection, including reselection.
  final MpAction action;

  /// Optional supported icon used while selected.
  final String? selectedIcon;

  /// Whether the destination accepts taps.
  final bool enabled;
  final MpWidget? child, selectedChild;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'icon': widgetIconName(icon, 'icon'),
    'label': _label(label),
    'action': action.toJson(),
    'enabled': enabled,
    if (selectedIcon != null)
      'selectedIcon': widgetIconName(selectedIcon!, 'selectedIcon'),
  };

  static String _label(String value) {
    final label = requiredWidgetString(value, 'label');
    if (label.length > 512) {
      throw ArgumentError.value(value, 'label', 'Use at most 512 characters.');
    }
    return label;
  }
}

/// A label-first tab with an optional icon and a developer-defined action.
final class MpTabItem implements MpJsonEncodable {
  const MpTabItem({
    required this.label,
    required this.action,
    this.icon,
    this.enabled = true,
    this.child,
    this.selectedChild,
  });

  final String label;
  final MpAction action;
  final String? icon;
  final bool enabled;
  final MpWidget? child, selectedChild;

  @override
  Map<String, Object?> toJson() => {
    'label': MpBottomNavigationItem._label(label),
    'action': action.toJson(),
    'enabled': enabled,
    if (icon != null) 'icon': widgetIconName(icon!, 'icon'),
  };
}

MpNode buildTabBarNode({
  required List<MpTabItem> items,
  required Object selectedIndex,
  required num height,
  String? backgroundColor,
  String? indicatorColor,
  String? selectedItemColor,
  String? unselectedItemColor,
}) {
  if (items.length < 2 || items.length > 8) {
    throw ArgumentError.value(items, 'items', 'Use from two to eight items.');
  }
  return MpNode(
    'tabBar',
    props: {
      'items': items,
      'selectedIndex': _selection(selectedIndex, items.length),
      'height': _bounded(height, 'height', 48, 128),
      ..._navigationColors(
        backgroundColor,
        indicatorColor,
        selectedItemColor,
        unselectedItemColor,
      ),
    },
  );
}

MpNode buildBottomNavigationBarNode({
  required List<MpBottomNavigationItem> items,
  Object selectedIndex = 0,
  String labelBehavior = 'alwaysShow',
  num height = 80,
  num elevation = 0,
  String? backgroundColor,
  String? indicatorColor,
  String? selectedItemColor,
  String? unselectedItemColor,
}) {
  if (items.length < 2 || items.length > 5) {
    throw ArgumentError.value(items, 'items', 'Use from two to five items.');
  }
  if (!const {
    'alwaysShow',
    'onlyShowSelected',
    'alwaysHide',
  }.contains(labelBehavior)) {
    throw ArgumentError.value(
      labelBehavior,
      'labelBehavior',
      'Invalid label behavior.',
    );
  }
  return MpNode(
    'bottomNavigationBar',
    props: <String, Object?>{
      'items': items,
      'selectedIndex': _selection(selectedIndex, items.length),
      'labelBehavior': labelBehavior,
      'height': _bounded(height, 'height', 64, 128),
      'elevation': _bounded(elevation, 'elevation', 0, 24),
      ..._navigationColors(
        backgroundColor,
        indicatorColor,
        selectedItemColor,
        unselectedItemColor,
      ),
    },
  );
}

Object _selection(Object value, int itemCount) {
  if (value is int && value >= 0 && value < itemCount) return value;
  if (value is String && value.length <= 512) {
    return widgetBindingExpression(value, 'selectedIndex');
  }
  throw ArgumentError.value(
    value,
    'selectedIndex',
    'Use an item index or a full binding.',
  );
}

Map<String, Object?> _navigationColors(
  String? background,
  String? indicator,
  String? selected,
  String? unselected,
) => {
  for (final entry in {
    'backgroundColor': background,
    'indicatorColor': indicator,
    'selectedItemColor': selected,
    'unselectedItemColor': unselected,
  }.entries)
    if (entry.value != null) entry.key: themeTypographyColor(entry.value!),
};

num _bounded(num value, String name, num minimum, num maximum) {
  if (!value.isFinite || value < minimum || value > maximum) {
    throw ArgumentError.value(
      value,
      name,
      'Use a finite number between $minimum and $maximum.',
    );
  }
  return value;
}
