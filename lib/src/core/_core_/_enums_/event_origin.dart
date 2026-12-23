part of '_enums.dart';

/// Defines which event origins a reaction accepts relative to the owning
/// feature module ([Shelf] or [Activity]).
enum EventOrigin {
  /// Accepts events originated from inside the same feature module only.
  internal,

  /// Accepts events originated from outside the owning feature module only.
  external,

  /// Accepts events from both internal and external origins.
  any;

  /// Evaluates whether this origin filter matches [isInternal].
  bool matches({required bool isInternal}) {
    return switch (this) {
      EventOrigin.internal => isInternal,
      EventOrigin.external => !isInternal,
      EventOrigin.any => true,
    };
  }
}
