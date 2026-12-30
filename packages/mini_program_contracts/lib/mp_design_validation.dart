/// Shared wire checks for layout values, theme tokens and typography.
abstract final class MpDesignValidation {
  static final _token = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,63}$');
  static final _color = RegExp(r'^#(?:[\da-fA-F]{6}|[\da-fA-F]{8})$');
  static final _binding = RegExp(r'^\{\{\s*[a-zA-Z_]\w*(?:\.[\w-]+)*\s*\}\}$');
  static bool binding(Object? value) =>
      value is String && _binding.hasMatch(value);
  static bool token(Object? value) =>
      value is String &&
      value.startsWith('@') &&
      _token.hasMatch(value.substring(1));
  static Never _bad(String path, String expected) =>
      throw FormatException('$path must be $expected.');
  static Map<String, dynamic> object(
    Object? value,
    String path, [
    Set<String>? keys,
  ]) {
    if (value is! Map || value.keys.any((key) => key is! String)) {
      _bad(path, 'an object');
    }
    final map = value.cast<String, dynamic>();
    if (keys != null) {
      for (final key in map.keys) {
        if (!keys.contains(key)) _bad('$path.$key', 'a supported field');
      }
    }
    return map;
  }

  static void metric(
    Object? value,
    String path, {
    num min = 0,
    num max = 4096,
    bool dynamicValue = true,
  }) {
    if (dynamicValue && (binding(value) || token(value))) return;
    if (value is! num || !value.isFinite || value < min || value > max) {
      _bad(path, 'a finite number between $min and $max');
    }
  }

  static void color(Object? value, String path, {bool literal = false}) {
    if (value is String &&
        (_color.hasMatch(value) ||
            (!literal &&
                (_token.hasMatch(value) || token(value) || binding(value))))) {
      return;
    }
    _bad(path, 'a color');
  }

  static void choice(Object? value, String path, Set<String> options) {
    if (!options.contains(value)) _bad(path, 'one of $options');
  }

  static void theme(Map<String, dynamic> props) {
    object(props, 'theme', {
      'colors',
      'spacing',
      'radii',
      'shadows',
      'components',
      'typography',
    });
    for (final group in props.entries) {
      final values = object(group.value, group.key);
      if (values.length > 64) _bad(group.key, 'at most 64 entries');
      for (final entry in values.entries) {
        final path = '${group.key}.${entry.key}';
        if (!_token.hasMatch(entry.key)) _bad(path, 'a token name');
        switch (group.key) {
          case 'colors':
            color(entry.value, path, literal: true);
          case 'typography':
            textStyle(entry.value, path);
            final seen = <String>{};
            String? name = entry.key;
            while (name != null && values.containsKey(name)) {
              if (!seen.add(name) || seen.length > 8) {
                _bad(path, 'an acyclic chain up to 8 variants');
              }
              final parent = object(values[name], path)['inherit'];
              name = parent is String ? parent : null;
            }
          case 'shadows':
            shadows(entry.value, path);
          case 'components':
            object(entry.value, path);
          default:
            metric(entry.value, path, max: 128, dynamicValue: false);
        }
      }
    }
  }

  static void shadows(Object? value, String path) {
    if (value is! List || value.length > 4) _bad(path, 'up to four shadows');
    for (final shadow in value) {
      final map = object(shadow, path, {
        'color',
        'offsetX',
        'offsetY',
        'spreadRadius',
        'blurRadius',
      });
      for (final e in map.entries) {
        if (e.key == 'color') {
          color(e.value, path);
        } else {
          metric(
            e.value,
            path,
            min: e.key == 'blurRadius' ? 0 : -128,
            max: 128,
            dynamicValue: false,
          );
        }
      }
    }
  }

  static const weights = {
    'regular',
    'thin',
    'light',
    'medium',
    'semibold',
    'bold',
    'black',
    'w100',
    'w200',
    'w300',
    'w400',
    'w500',
    'w600',
    'w700',
    'w800',
    'w900',
  };
  static const maxTextLength = 65536;
  static const maxSpanDepth = 8;
  static const maxSpans = 256;
  static const paragraphKeys = {
    'medium',
    'expanded',
    'semanticLabel',
    'textWidthBasis',
    'leadingDistribution',
    'applyHeightToFirstAscent',
    'applyHeightToLastDescent',
    'strutHeight',
  };
  static const fittingKeys = {
    'autoSize',
    'minFontSize',
    'expandable',
    'moreLabel',
    'lessLabel',
    'ellipsis',
  };

  static void paragraph(Map<String, dynamic> props, String path) {
    for (final key in ['medium', 'expanded']) {
      if (props.containsKey(key)) {
        textStyle(props[key], '$path.$key', branch: true);
      }
    }
    for (final key in [
      'applyHeightToFirstAscent',
      'applyHeightToLastDescent',
      'autoSize',
      'expandable',
    ]) {
      if (props.containsKey(key) && props[key] is! bool) {
        _bad('$path.$key', 'boolean');
      }
    }
    for (final key in ['semanticLabel', 'moreLabel', 'lessLabel', 'ellipsis']) {
      if (!props.containsKey(key)) continue;
      final value = props[key];
      if (value is! String ||
          value.trim().isEmpty ||
          value.length > (key == 'semanticLabel' ? 1024 : 64)) {
        _bad('$path.$key', 'a bounded label');
      }
    }
    if (props.containsKey('textWidthBasis')) {
      choice(props['textWidthBasis'], path, {'parent', 'longestLine'});
    }
    if (props.containsKey('leadingDistribution')) {
      choice(props['leadingDistribution'], path, {'even', 'proportional'});
    }
    if (props.containsKey('strutHeight')) {
      metric(
        props['strutHeight'],
        path,
        min: 0.1,
        max: 10,
        dynamicValue: false,
      );
    }
    if (props.containsKey('minFontSize')) {
      if (props['autoSize'] != true) {
        _bad(path, 'auto-sized when minFontSize is specified');
      }
      metric(props['minFontSize'], path, min: 1, max: 256, dynamicValue: false);
    }
    if ((props['expandable'] == true || props.containsKey('ellipsis')) &&
        props['maxLines'] == null) {
      _bad(path, 'line limited for expansion or custom ellipsis');
    }
    if (props.containsKey('maxLines') &&
        (props['maxLines'] is! int ||
            props['maxLines'] < 1 ||
            props['maxLines'] > 1024)) {
      _bad(path, 'limited to 1-1024 lines');
    }
    if (props.containsKey('size')) {
      metric(props['size'], path, min: 1, max: 256, dynamicValue: false);
    }
    if (props.containsKey('lineHeight')) {
      metric(props['lineHeight'], path, min: 0.1, max: 10, dynamicValue: false);
    }
    final data = props['data'];
    if (data is String && data.length > maxTextLength) {
      _bad(path, 'at most $maxTextLength code units');
    }
  }

  static void spans(Object? value, String path) {
    var count = 0, length = 0;
    void visit(Object? items, int depth) {
      if (items is! List ||
          items.isEmpty ||
          depth > maxSpanDepth ||
          (count += items.length) > maxSpans) {
        _bad(path, '1-256 total spans up to 8 levels deep');
      }
      for (final item in items) {
        final span = object(item, path);
        if (span.containsKey('child')) {
          object(item, path, {'child', 'alignment', 'baseline'});
          object(span['child'], path);
          if (span.containsKey('alignment')) {
            choice(span['alignment'], path, {
              'middle',
              'top',
              'bottom',
              'baseline',
              'aboveBaseline',
              'belowBaseline',
            });
          }
          if (span.containsKey('baseline')) {
            choice(span['baseline'], path, {'alphabetic', 'ideographic'});
          }
        } else {
          object(item, path, {
            'text',
            'style',
            'action',
            'children',
            'semanticLabel',
          });
          final text = span['text'];
          if (text is! String ||
              (text.isEmpty && !span.containsKey('children')) ||
              (length += text.length) > maxTextLength) {
            _bad(path, 'bounded text');
          }
          if (span.containsKey('style')) textStyle(span['style'], path);
          if (span.containsKey('semanticLabel')) {
            paragraph({'semanticLabel': span['semanticLabel']}, path);
          }
          if (span.containsKey('action')) object(span['action'], path);
          if (span.containsKey('children')) visit(span['children'], depth + 1);
        }
      }
    }

    visit(value, 1);
  }

  static void textStyle(Object? value, String path, {bool branch = false}) {
    final map = object(value, path, {
      'size',
      'weight',
      'lineHeight',
      'color',
      'italic',
      'fontFamily',
      'fontFamilyFallback',
      'fontFeatures',
      'fontVariations',
      'backgroundColor',
      'decorationColor',
      'decorationStyle',
      'decorationThickness',
      'gradient',
      'strokeWidth',
      'strokeColor',
      if (!branch) ...['medium', 'expanded', 'inherit'],
      'letterSpacing',
      'wordSpacing',
      'decoration',
      'shadows',
    });
    for (final e in map.entries) {
      final v = e.value, p = '$path.${e.key}';
      switch (e.key) {
        case 'color':
        case 'decorationColor':
        case 'strokeColor':
        case 'backgroundColor':
          color(v, p);
        case 'weight':
          choice(v, p, weights);
        case 'decorationStyle':
          choice(v, p, {'solid', 'double', 'dotted', 'dashed', 'wavy'});
        case 'decorationThickness':
        case 'strokeWidth':
          metric(v, p, min: 0.01, max: 12, dynamicValue: false);
        case 'gradient':
          decoration({'gradient': v}, p);
          choice((v as Map)['direction'], p, {
            'horizontal',
            'vertical',
            'diagonal',
          });
        case 'fontFamilyFallback':
          if (v is! List ||
              v.length > 8 ||
              v.any((a) => a is! String || !_token.hasMatch(a))) {
            _bad(p, 'up to 8 registered aliases');
          }
        case 'fontFeatures':
        case 'fontVariations':
          final tags = object(v, p);
          if (tags.length > 16) _bad(p, 'up to 16 font tags');
          for (final tag in tags.entries) {
            if (!RegExp(r'^[a-zA-Z0-9 ]{4}$').hasMatch(tag.key)) {
              _bad(p, 'a four character OpenType tag');
            }
            final feature = e.key == 'fontFeatures';
            if (feature && tag.value is! int) _bad(p, 'an integer');
            metric(
              tag.value,
              p,
              min: feature ? 0 : -32768,
              max: feature ? 65535 : 32767,
              dynamicValue: false,
            );
          }
        case 'medium':
        case 'expanded':
          textStyle(v, p, branch: true);
        case 'inherit':
          if (v is! String || !_token.hasMatch(v)) {
            _bad(p, 'a typography token');
          }
        case 'italic':
          if (v is! bool) _bad(p, 'boolean');
        case 'fontFamily':
          if (v is! String || !_token.hasMatch(v)) {
            _bad(p, 'a registered font key');
          }
        case 'decoration':
          choice(v, p, {'none', 'underline', 'overline', 'lineThrough'});
        case 'size':
          metric(v, p, min: 1, max: 256);
        case 'lineHeight':
          metric(v, p, min: 0.1, max: 10);
        case 'shadows':
          if (!token(v)) shadows(v, p);
        default:
          metric(v, p, min: -16, max: 64);
      }
    }
  }

  static void constraints(Object? value, String path) {
    final map = object(value, path, {
      'minWidth',
      'maxWidth',
      'minHeight',
      'maxHeight',
    });
    for (final e in map.entries) {
      metric(e.value, '$path.${e.key}', dynamicValue: false);
    }
    for (final axis in ['Width', 'Height']) {
      if ((map['min$axis'] ?? 0) > (map['max$axis'] ?? 4096)) {
        _bad(path, 'ordered constraints');
      }
    }
  }

  static void insets(Object? value, String path, {bool corners = false}) {
    final map = object(
      value,
      path,
      corners
          ? {'topLeft', 'topRight', 'bottomLeft', 'bottomRight'}
          : {'left', 'top', 'right', 'bottom'},
    );
    for (final e in map.entries) {
      metric(e.value, '$path.${e.key}', max: 1024);
    }
  }

  static void decoration(Object? value, String path) {
    final map = object(value, path, {
      'color',
      'borderRadius',
      'border',
      'shape',
      'shadows',
      'gradient',
      'image',
    });
    if (map.containsKey('color')) color(map['color'], '$path.color');
    if (map.containsKey('shape')) {
      choice(map['shape'], path, {'circle', 'rectangle'});
    }
    if (map.containsKey('borderRadius')) {
      if (map['shape'] == 'circle') _bad(path, 'a circle without corner radii');
      insets(map['borderRadius'], '$path.borderRadius', corners: true);
    }
    if (map.containsKey('border')) {
      final sides = object(map['border'], '$path.border', {
        'top',
        'bottom',
        'left',
        'right',
      });
      for (final e in sides.entries) {
        final side = object(e.value, '$path.border.${e.key}', {
          'color',
          'width',
        });
        color(side['color'], path);
        metric(side['width'], path, max: 128);
      }
      if (map['shape'] == 'circle' &&
          (sides.length != 4 ||
              sides.values.any(
                (side) =>
                    side['color'] != sides.values.first['color'] ||
                    side['width'] != sides.values.first['width'],
              ))) {
        _bad(path, 'a circle with a uniform border');
      }
    }
    if (map.containsKey('shadows') && !token(map['shadows'])) {
      shadows(map['shadows'], '$path.shadows');
    }
    if (map.containsKey('gradient')) {
      final gradient = object(map['gradient'], '$path.gradient', {
        'direction',
        'colors',
        'radius',
      });
      choice(gradient['direction'], path, {
        'horizontal',
        'diagonal',
        'vertical',
        'radial',
      });
      final colors = gradient['colors'];
      if (colors is! List || colors.length < 2 || colors.length > 8) {
        _bad(path, 'two to eight gradient colors');
      }
      for (final c in colors) {
        color(c, path);
      }
      if (gradient.containsKey('radius')) {
        metric(
          gradient['radius'],
          path,
          min: 0.01,
          max: 10,
          dynamicValue: false,
        );
      }
    }
    if (map.containsKey('image')) {
      final image = object(map['image'], '$path.image', {
        'type',
        'props',
        'children',
      });
      if (image['type'] != 'image') _bad('$path.image', 'an image node');
    }
  }
}
