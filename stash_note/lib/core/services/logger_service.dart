import 'dart:developer' as developer;

/// App logger. Writes to the platform log only — nothing ever leaves the
/// device.
class LoggerService {
  const LoggerService();

  static const _name = 'StashNote';

  void info(String message) => developer.log(message, name: _name);

  void warning(String message, [Object? error]) =>
      developer.log(message, name: _name, level: 900, error: error);

  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      developer.log(
        message,
        name: _name,
        level: 1000,
        error: error,
        stackTrace: stackTrace,
      );
}
