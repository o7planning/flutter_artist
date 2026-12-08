part of '../../core.dart';

/// Represents a tri-state patch input value for a single form property:
/// - Omitted from [FormPatch]: untouched.
/// - [XVal.ignore]: explicitly ignored (untouched).
/// - [XVal.set]: explicitly applied (including `null` to clear a field).
class XVal<T> {
  final bool use;
  final T? value;

  const XVal({
    this.use = false,
    this.value,
  });

  /// Explicitly ignores this patch input so the current field value is kept.
  const XVal.ignore()
      : use = false,
        value = null;

  /// Explicitly sets this patch input to [value] (can be `null` to clear).
  const XVal.set(T? value)
      : use = true,
        value = value;
}
