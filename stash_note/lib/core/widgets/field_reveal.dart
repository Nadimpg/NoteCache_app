import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Scrolls a [RevealTarget] into view whenever [requests] emits its id —
/// for example the first invalid field after a failed save, which may be
/// off-screen. Pair with a controller stream such as
/// `ItemFormController.revealRequests`.
///
/// Targets must stay built while off-screen, so use it with a
/// non-lazy scroll view (`SingleChildScrollView`), not a `ListView`.
class FieldRevealScope extends StatefulWidget {
  const FieldRevealScope({
    super.key,
    required this.requests,
    required this.child,
  });

  final Stream<String> requests;
  final Widget child;

  @override
  State<FieldRevealScope> createState() => _FieldRevealScopeState();
}

class _FieldRevealScopeState extends State<FieldRevealScope> {
  final _targets = <String, BuildContext>{};
  StreamSubscription<String>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(FieldRevealScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.requests != widget.requests) {
      _subscription?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription = widget.requests.listen((id) {
      final target = _targets[id];
      if (!mounted || target == null || !target.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          // Leave room above for the label and any section header.
          alignment: 0.15,
          duration: AppMotion.slow,
          curve: AppMotion.standard,
        ),
      );
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _RevealRegistry(targets: _targets, child: widget.child);
}

class _RevealRegistry extends InheritedWidget {
  const _RevealRegistry({required this.targets, required super.child});

  final Map<String, BuildContext> targets;

  @override
  bool updateShouldNotify(_RevealRegistry oldWidget) => false;
}

/// Marks [child] as the place to scroll to for [id] inside a
/// [FieldRevealScope].
class RevealTarget extends StatefulWidget {
  const RevealTarget({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  State<RevealTarget> createState() => _RevealTargetState();
}

class _RevealTargetState extends State<RevealTarget> {
  Map<String, BuildContext>? _targets;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _register();
  }

  @override
  void didUpdateWidget(RevealTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _unregister(oldWidget.id);
      _register();
    }
  }

  void _register() {
    _targets = context
        .getInheritedWidgetOfExactType<_RevealRegistry>()
        ?.targets;
    _targets?[widget.id] = context;
  }

  void _unregister(String id) {
    if (identical(_targets?[id], context)) _targets?.remove(id);
  }

  @override
  void dispose() {
    _unregister(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
