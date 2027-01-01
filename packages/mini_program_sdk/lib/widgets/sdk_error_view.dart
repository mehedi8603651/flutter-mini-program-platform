import 'package:flutter/material.dart';
import '../compatibility_policy.dart';
import '../mini_program_failure.dart';

/// Only the host supplies actions. Raw diagnostics and publisher text stay out of this view.
class SdkErrorView extends StatelessWidget {
  const SdkErrorView({
    super.key,
    required this.failure,
    this.onRetry,
    this.onUpdate,
    this.onClose,
  });
  final MiniProgramFailure failure;
  final VoidCallback? onRetry, onUpdate, onClose;
  @override
  Widget build(BuildContext context) {
    final state = MiniProgramAvailability.fromFailure(failure);
    final update = state == MiniProgramAvailability.updateRequired;
    final retry =
        state == MiniProgramAvailability.offline ||
        state == MiniProgramAvailability.serviceUnavailable;
    final navigator = Navigator.maybeOf(context);
    final close =
        onClose ??
        (navigator != null && navigator.canPop()
            ? () => navigator.maybePop()
            : null);
    final message = switch (state) {
      MiniProgramAvailability.offline =>
        'Check your internet connection and try again.',
      MiniProgramAvailability.updateRequired =>
        'Update the host app to open this mini app.',
      MiniProgramAvailability.removed => 'This mini app has been removed.',
      MiniProgramAvailability.capabilityMissing =>
        'This app does not support a required feature.',
      MiniProgramAvailability.maintenance =>
        'This mini app is being maintained. Please try again later.',
      _ => 'This mini app cannot open right now. Please try again later.',
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  state.label,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (retry && onRetry != null)
                TextButton(onPressed: onRetry, child: const Text('Retry')),
              if (update && onUpdate != null)
                TextButton(
                  onPressed: onUpdate,
                  child: const Text('Update app'),
                ),
              if (close != null)
                TextButton(onPressed: close, child: const Text('Back')),
            ],
          ),
        ),
      ),
    );
  }
}
