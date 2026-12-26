import 'package:flutter/material.dart';

/// Default loading view used while the SDK resolves a mini-program.
class SdkLoadingView extends StatelessWidget {
  const SdkLoadingView({
    super.key,
    this.title = 'Loading mini-program',
    this.message = 'Preparing the latest experience...',
    this.accentColor,
  });

  final String title;
  final String message;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? Theme.of(context).colorScheme.primary;
    return Center(
      child: CircularProgressIndicator(
        color: color,
        semanticsLabel: [title, message].where((s) => s.isNotEmpty).join('. '),
      ),
    );
  }
}
