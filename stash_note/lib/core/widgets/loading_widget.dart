import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Centered loading indicator for a screen or section.
///
/// Stays invisible for [delay] so that fast local loads (most SQLite
/// queries) finish without a distracting flash, then fades in.
class LoadingWidget extends StatefulWidget {
  const LoadingWidget({
    super.key,
    this.message,
    this.delay = const Duration(milliseconds: 300),
  });

  /// Optional text under the spinner, e.g. "Restoring backup…".
  final String? message;
  final Duration delay;

  @override
  State<LoadingWidget> createState() => _LoadingWidgetState();
}

class _LoadingWidgetState extends State<LoadingWidget> {
  Timer? _timer;
  // Purely visual, widget-local state (allowed by CLAUDE.md rule 2).
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _isVisible = true;
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) setState(() => _isVisible = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      liveRegion: true,
      label: widget.message ?? 'Loading',
      child: ExcludeSemantics(
        child: Center(
          child: AnimatedOpacity(
            opacity: _isVisible ? 1 : 0,
            duration: AppMotion.of(context, AppMotion.medium),
            curve: AppMotion.standard,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                    dimension: 32,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  if (widget.message != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      widget.message!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
