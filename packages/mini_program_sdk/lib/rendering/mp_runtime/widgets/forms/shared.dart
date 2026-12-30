part of '../../../mp_screen_renderer.dart';

// EditableText intentionally has no Material field wrapper. Supply an explicit
// accessible focus operation and label, used by accessibility and UI automation.
class _MpEditableField extends StatelessWidget {
  const _MpEditableField({required this.label, required this.child});
  final String label;
  final EditableText child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    onTap: child.readOnly ? null : child.focusNode.requestFocus,
    child: child,
  );
}

class _MpFieldFrame extends StatelessWidget {
  const _MpFieldFrame({
    required this.label,
    required this.child,
    this.hint,
    this.error,
    this.theme,
  });

  final String label;
  final String? hint;
  final String? error;
  final Widget child;
  final _MpThemeData? theme;

  @override
  Widget build(BuildContext context) {
    final field = _FieldPresentation.of(context);
    final prefix = field?.slot('prefix'), suffix = field?.slot('suffix');
    return Padding(
      padding: EdgeInsets.only(bottom: theme?.space('fieldGap', 12) ?? 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (label.isNotEmpty) ...<Widget>[
            Text(
              label,
              style: _mpThemeTextStyle(
                context,
                field?.bindings ?? _MpRenderBindings(theme: theme),
                'fieldLabel',
                defaultColor:
                    field?.color('labelColor') ??
                    _mpThemeToken(
                      theme,
                      'text',
                      fallback: const Color(0xFF111827),
                    ),
                defaultSize: 14,
                defaultWeight: 'semibold',
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (prefix == null && suffix == null)
            child
          else
            Row(
              children: [
                if (prefix != null) prefix,
                Expanded(child: child),
                if (suffix != null) suffix,
              ],
            ),
          if (field?.slot('counter') case final counter?) counter,
          if (error == null && field?.slot('helper') != null)
            field!.slot('helper')!,

          if (hint != null && hint!.isNotEmpty && error == null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              hint!,
              style: _mpThemeTextStyle(
                context,
                field?.bindings ?? _MpRenderBindings(theme: theme),
                'fieldHint',
                defaultColor:
                    field?.color('hintColor') ??
                    field?.color('helperColor') ??
                    _mpThemeToken(
                      theme,
                      'textMuted',
                      fallback: const Color(0xFF6B7280),
                    ),
                defaultSize: 12,
                defaultWeight: 'regular',
              ),
            ),
          ],
          if (error != null) ...<Widget>[
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child:
                  field?.slot('error') ??
                  Text(
                    error!,
                    style: _mpThemeTextStyle(
                      context,
                      field?.bindings ?? _MpRenderBindings(theme: theme),
                      'fieldError',
                      defaultColor:
                          field?.color('errorColor') ??
                          _mpThemeToken(
                            theme,
                            'danger',
                            fallback: const Color(0xFFB91C1C),
                          ),
                      defaultSize: 12,
                      defaultWeight: 'regular',
                    ),
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

BoxDecoration _fieldDecoration({
  String? error,
  _FieldPresentation? field,
  bool focused = false,
  _MpThemeData? theme,
}) {
  return BoxDecoration(
    color:
        field?.color("backgroundColor") ??
        _mpThemeToken(theme, 'surface', fallback: const Color(0xFFFFFFFF)),
    border: Border.all(
      color:
          (error != null
              ? field?.color("errorColor")
              : focused
              ? field?.color("focusedBorderColor")
              : field?.color("borderColor")) ??
          (error != null
              ? _mpThemeToken(
                  theme,
                  'danger',
                  fallback: const Color(0xFFDC2626),
                )
              : focused
              ? _mpThemeToken(theme, 'focus', fallback: const Color(0xFF0B7A75))
              : _mpThemeToken(
                  theme,
                  'border',
                  fallback: const Color(0xFFD1D5DB),
                )),
      width:
          (field?.node.props['borderWidth'] as num?)?.toDouble() ??
          (focused ? 2 : 1),
    ),
    borderRadius: BorderRadius.circular(
      (field?.node.props['borderRadius'] as num?)?.toDouble() ??
          theme?.radius('control', 8) ??
          8,
    ),
  );
}

TextInputType _keyboardType(String? value) {
  return switch (value) {
    'email' => TextInputType.emailAddress,
    'number' => TextInputType.number,
    'phone' => TextInputType.phone,
    'url' => TextInputType.url,
    _ => TextInputType.text,
  };
}

List<Map<String, dynamic>> _options(_MpNode node) {
  return (node.props['options'] as List)
      .whereType<Map>()
      .map((option) => Map<String, dynamic>.from(option))
      .toList(growable: false);
}

Map<String, dynamic>? _optionForValue(_MpNode node, String value) {
  for (final option in _options(node)) {
    if (option['value'] == value) {
      return option;
    }
  }
  return null;
}

class _MpOptionDialog extends StatelessWidget {
  const _MpOptionDialog({
    required this.title,
    required this.options,
    this.field,
    required this.onSelected,
  });

  final String title;
  final _FieldPresentation? field;
  final List<Map<String, dynamic>> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in options)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(option['value'] as String),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child:
                          field?.slot('option${options.indexOf(option)}') ??
                          Text(
                            option['label'] as String,
                            style: const TextStyle(
                              color: Color(0xFF111827),
                              fontSize: 15,
                            ),
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MpCheckMark extends StatelessWidget {
  const _MpCheckMark({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: checked ? const Color(0xFF0B7A75) : const Color(0xFFFFFFFF),
        border: Border.all(color: const Color(0xFF0B7A75), width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: SizedBox(
        width: 20,
        height: 20,
        child: Center(
          child: checked
              ? const DecoratedBox(
                  decoration: BoxDecoration(color: Color(0xFFFFFFFF)),
                  child: SizedBox(width: 10, height: 10),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _MpRadioMark extends StatelessWidget {
  const _MpRadioMark({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF0B7A75), width: 1.5),
      ),
      child: SizedBox(
        width: 20,
        height: 20,
        child: Center(
          child: checked
              ? const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF0B7A75),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 10, height: 10),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}
