# Typography for mini-program authors

Use matching contracts, UI and SDK revisions. Existing calls without new options keep their JSON defaults. Older strict renderers can reject new fields. The authoring API is pure Dart.

## A responsive price

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

MpNode price() => MpTheme(
  data: const MpThemeData(
    typography: {
      'body': MpTextStyle(size: 16, fontFamilyFallback: ['localBody']),
      'price': MpTextStyle(
        inherit: 'body',
        size: 22,
        weight: MpFontWeight.w700,
        fontFeatures: {'tnum': 1},
        medium: MpTextStyle(size: 26),
      ),
    },
  ),
  child: MpText(
    '{{state.price}}',
    variant: 'price',
    expanded: const MpTextStyle(size: 32),
    maxLines: 1,
    autoSize: true,
    minFontSize: 14,
    overflow: MpTextOverflow.ellipsis,
  ),
);
```

- Text, headings and rich text use the available width, falling back to the viewport for unbounded width. The default medium and expanded thresholds are 600 and 840 logical pixels. A page can override both. Component label styles use viewport width with the same thresholds.
- A variant inherits from its named parent first. Each layer applies base, medium, then expanded values. Local style overrides the variant, explicitly serialized text properties override the style, then node-level responsive styles apply. Nested themes merge matching variants. Responsive branches contain leaf styles.
- Use the same theme with different values for light and dark screens. The host can register local aliases by wrapping its mini-program subtree with `MpFontRegistry(families: const {'localBody': 'MyBundledFont'}, child: child)`. Fonts must already be available to Flutter. Unregistered aliases are ignored. The renderer never fetches a font URL.
- Component variants include `appBarTitle`, `button`, `input`, `fieldLabel`, `fieldHint`, `fieldError`, `navigationLabel`, `chip`, `badge`, `dialogTitle`, `dialogBody` and `dialogAction`. The app bar default is for a direct title text node without an explicit variant.

## Styled spans

```dart
MpNode offer() => MpRichText(
  maxLines: 2,
  overflow: MpTextOverflow.ellipsis,
  textWidthBasis: MpTextWidthBasis.longestLine,
  leadingDistribution: MpLeadingDistribution.even,
  strutHeight: 1.35,
  spans: [
    const MpTextSpan(
      text: 'Today ',
      children: [
        MpTextSpan(
          text: '25% off',
          semanticLabel: '25 percent off',
          style: MpTextStyle(
            backgroundColor: '#FFF4B8',
            decoration: MpTextDecoration.underline,
            decorationColor: '#B33F12',
            decorationThickness: 1.5,
            decorationStyle: MpDecorationStyle.wavy,
          ),
        ),
      ],
    ),
    MpWidgetSpan(
      alignment: MpPlaceholderAlignment.baseline,
      baseline: MpTextBaseline.alphabetic,
      child: MpText('New'),
    ),
  ],
);
```

Rich text accepts selection, direction, locale, alignment, wrapping and overflow controls. Each text span can carry its own action. A span action applies to that span's own text. Put actions on interactive children separately. Use span-level labels when inline actions need distinct accessibility descriptions. Keep `applyHeightToFirstAscent` and `applyHeightToLastDescent` enabled unless tight leading is intentional.

## Fitting and expansion

```dart
MpNode description(String body) => MpText(
  body,
  maxLines: 3,
  expandable: true,
  moreLabel: 'Read more',
  lessLabel: 'Show less',
  ellipsis: '...',
  selectable: true,
);
```

Fitting, custom ellipsis and expansion are opt-in on `MpText` and `MpHeading`. Give auto-size a finite box or a line limit within a finite width. It uses the system text scaler, tries up to eight binary-search steps and never enlarges the original size. If the floor still overflows, the configured overflow or truncation applies. Expansion and custom suffixes require a line limit. Leave room for the toggle and expanded text in a scrollable parent. The toggle supports tap, Enter and Space. Custom truncation preserves grapheme boundaries and keeps the original accessibility text.

## Effects and limits

Use `gradient: MpLinearGradient(colors: ['#2855DF', '#9125AC'])` for a linear foreground. A positive `strokeWidth` paints outlines. Use `strokeColor` for a solid outline or combine with a gradient for a gradient outline. Foreground gradients use the available width and a nominal line height. Font features and variation axes depend on platform and font support.

| Resource | Limit |
|---|---|
| Body or combined rich text | 65,536 UTF-16 code units |
| Rich text spans | 256 total, eight levels |
| Theme inheritance | Eight variants |
| Font size and line height | 1-256 and 0.1-10 |
| Lines | 1-1,024 when specified |
| Fallback aliases | Eight |
| OpenType features and variations | 16 four-character tags each |
| Shadows | Four, blur radius up to 128 |
| Stroke and decoration thickness | 0.01-12 |
| Linear gradient | Two to eight colors |

The SDK repeats validation for downloaded JSON. A resolved text value exceeding its remaining budget renders as empty text. Split long documents into multiple paragraphs. Overall screen budgets still apply.
