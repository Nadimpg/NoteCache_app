import 'package:uuid/uuid.dart';

/// Generates primary keys (UUID v4). Injectable for deterministic tests.
class IdGenerator {
  const IdGenerator();

  static const _uuid = Uuid();

  String newId() => _uuid.v4();
}
