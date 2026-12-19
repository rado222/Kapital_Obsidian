import 'package:uuid/uuid.dart';

/// Generates chronologically sortable UUID v7 identifiers for offline-first entities.
abstract final class IdGenerator {
  static const Uuid _uuid = Uuid();

  static String newId() => _uuid.v7();
}
