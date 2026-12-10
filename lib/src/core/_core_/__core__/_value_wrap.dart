part of '../core.dart';

/// Tri-state wrapper for a plain property or criterion value:
/// - [PlainValueWrap.of]: applies the given value (including `null` to clear).
/// - [PlainValueWrap.useIfNotNull]: applies the value if non-null; otherwise ignores.
/// - [PlainValueWrap.ignore]: ignores the patch entry and preserves the current value.
class PlainValueWrap<VALUE extends Object> {
  final VALUE? value;
  final bool use;

  const PlainValueWrap._(this.value, this.use);

  const PlainValueWrap.of(this.value) : use = true;

  factory PlainValueWrap.useIfNotNull(VALUE? value) {
    if (value == null) {
      return PlainValueWrap<VALUE>.ignore();
    }
    return PlainValueWrap<VALUE>._(value, true);
  }

  const PlainValueWrap.ignore()
      : value = null,
        use = false;

  @override
  String toString() {
    return use ? "PlainValueWrap($value)" : "PlainValueWrap.ignore()";
  }
}

/// Tri-state wrapper for a single- or multi-selection option value:
/// - [OptValueWrap.single] / [OptValueWrap.multi]: applies the selection (empty clears).
/// - [OptValueWrap.useSingleIfNotNull] / [OptValueWrap.useMultiIfNotNull]: applies if non-null; otherwise ignores.
/// - [OptValueWrap.ignore]: ignores the patch entry and preserves the current selection.
class OptValueWrap<VALUE extends Object> {
  final List<VALUE> values;
  final bool use;

  const OptValueWrap._(this.values, this.use);

  factory OptValueWrap.single(VALUE? value) {
    if (value == null) {
      return OptValueWrap<VALUE>._([], true);
    }
    return OptValueWrap<VALUE>._([value], true);
  }

  factory OptValueWrap.multi(List<VALUE?> values) {
    return OptValueWrap<VALUE>._(values.whereType<VALUE>().toList(), true);
  }

  factory OptValueWrap.useSingleIfNotNull(VALUE? value) {
    if (value == null) {
      return OptValueWrap<VALUE>.ignore();
    }
    return OptValueWrap<VALUE>._([value], true);
  }

  factory OptValueWrap.useMultiIfNotNull(List<VALUE?>? values) {
    if (values == null) {
      return OptValueWrap<VALUE>.ignore();
    }
    return OptValueWrap<VALUE>._(values.whereType<VALUE>().toList(), true);
  }

  const OptValueWrap.ignore()
      : values = const [],
        use = false;

  @override
  String toString() {
    return use ? "OptValueWrap($values)" : "OptValueWrap.ignore()";
  }
}
