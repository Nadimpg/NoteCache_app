import 'package:get/get.dart';

/// Tabs of the main shell, in display order.
enum ShellTab { home, allItems, favorites, settings }

class ShellController extends GetxController {
  final tab = ShellTab.home.obs;

  void select(ShellTab value) => tab.value = value;

  void selectIndex(int index) => tab.value = ShellTab.values[index];
}
