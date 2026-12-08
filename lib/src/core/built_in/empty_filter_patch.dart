part of '__built_in_model.dart';

/// No-op [FilterPatch] carrying no patch entries.
// No subclasses allowed.
final class EmptyFilterPatch extends FilterPatch {
  EmptyFilterPatch._();

  factory EmptyFilterPatch() => EmptyFilterPatch._();

  @override
  String toString() {
    return "EmptyFilterPatch()";
  }
}
