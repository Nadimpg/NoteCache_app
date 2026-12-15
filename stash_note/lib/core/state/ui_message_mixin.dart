import 'dart:async';

import 'package:get/get.dart';

/// Lets a controller ask its page to show a transient message (SnackBar)
/// without holding a `BuildContext`. Pages subscribe through
/// `UiMessageListener`.
mixin UiMessageMixin on GetxController {
  final _messages = StreamController<String>.broadcast();

  Stream<String> get messages => _messages.stream;

  void showMessage(String message) {
    if (!_messages.isClosed) _messages.add(message);
  }

  @override
  void onClose() {
    _messages.close();
    super.onClose();
  }
}
