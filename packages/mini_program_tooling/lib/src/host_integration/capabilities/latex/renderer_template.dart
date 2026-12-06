const String latexRendererSource = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_math_katex/flutter_math_katex.dart';

Widget buildMiniProgramLatex(
  BuildContext context, {
  required String data,
  required bool display,
  required TextStyle style,
  required TextAlign textAlign,
}) {
  if (!display) return MathText(data, style: style, textAlign: textAlign);

  final alignment = switch (textAlign) {
    TextAlign.right => Alignment.centerRight,
    TextAlign.left => Alignment.centerLeft,
    TextAlign.end => AlignmentDirectional.centerEnd,
    TextAlign.center => Alignment.center,
    TextAlign.start || TextAlign.justify => AlignmentDirectional.centerStart,
  };
  return Align(
    alignment: alignment,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        primary: false,
        child: Math.tex(
          data,
          mathStyle: MathStyle.display,
          textStyle: style,
          settings: const TexParserSettings(displayMode: true),
          onErrorFallback: (_) => Text('Invalid LaTeX formula', style: style),
        ),
      ),
    ),
  );
}
''';
