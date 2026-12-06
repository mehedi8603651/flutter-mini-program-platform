import 'package:flutter/widgets.dart';

/// Host-owned renderer for validated mini-program math content.
///
/// Display content is a standalone TeX expression. Inline content is a
/// paragraph whose TeX expressions are delimited by `\(...\)`.
typedef MiniProgramLatexRenderer =
    Widget Function(
      BuildContext context, {
      required String data,
      required bool display,
      required TextStyle style,
      required TextAlign textAlign,
    });
