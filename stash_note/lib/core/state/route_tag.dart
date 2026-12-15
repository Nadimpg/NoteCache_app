/// Gives every pushed copy of a route its own controller.
///
/// GetX 4 ignores a second `lazyPut` of a type while the first instance is
/// alive, so two open copies of the same screen (e.g. a reminder
/// notification opening item B while item A's form is open) would share
/// one controller — and saving B's form would update A. A binding calls
/// [next] and registers its controller under that tag; the page builder
/// calls [take] to pick it up. GetX runs a route's binding and then builds
/// its page synchronously (`GetPageRoute._getChild`), so the hand-over
/// can't be interleaved. Tagged controllers are still deleted when their
/// route is removed.
abstract final class RouteTag {
  static int _counter = 0;
  static String? _pending;

  /// A fresh tag for the route whose binding is running.
  static String next() => _pending = 'route-${++_counter}';

  /// The tag created by the binding that just ran.
  static String take() {
    final tag = _pending;
    if (tag == null) {
      throw StateError('RouteTag.take() called without a binding.');
    }
    _pending = null;
    return tag;
  }
}
