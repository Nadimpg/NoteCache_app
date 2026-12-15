import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Shows each message from [messages] as a SnackBar. Pair with a
/// controller using `UiMessageMixin`.
class UiMessageListener extends StatefulWidget {
  const UiMessageListener({
    super.key,
    required this.messages,
    required this.child,
  });

  final Stream<String> messages;
  final Widget child;

  @override
  State<UiMessageListener> createState() => _UiMessageListenerState();
}

class _UiMessageListenerState extends State<UiMessageListener> {
  StreamSubscription<String>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(UiMessageListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.messages != widget.messages) {
      _subscription?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription = widget.messages.listen((message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
