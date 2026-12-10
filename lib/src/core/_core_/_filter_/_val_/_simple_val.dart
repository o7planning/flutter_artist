part of '../../core.dart';

class SimpleVal extends Equatable {
  final dynamic value;

  const SimpleVal.ofString(String? this.value);

  const SimpleVal.ofDouble(double? this.value);

  const SimpleVal.ofInt(int? this.value);

  const SimpleVal.ofBool(bool? this.value);

  static bool isSimpleValue(Object? baseValue) {
    if (baseValue is String? ||
        baseValue is double? ||
        baseValue is int? ||
        baseValue is bool?) {
      return true;
    }
    return false;
  }

  static bool isSimpleDataType(Type dataType) {
    if (dataType == String ||
        dataType == double ||
        dataType == int ||
        dataType == bool) {
      return true;
    }
    return false;
  }

  @override
  List<Object?> get props => [value];
}

/// Converter function that transforms a raw range object [V] (such as
/// `DateTimeRange` or `RangeValues`) into a two-endpoint [SimpleRangeVal].
typedef SimpleRangeValConverter<V> = SimpleRangeVal? Function(V? rawValue);

/// Represents a two-endpoint range of primitive [SimpleVal] bounds
/// (`[start, end]`) for range criteria and [FilterOperator.between].
class SimpleRangeVal extends Equatable {
  final SimpleVal start;
  final SimpleVal end;

  const SimpleRangeVal({
    required this.start,
    required this.end,
  });

  SimpleRangeVal.ofString({
    required String? start,
    required String? end,
  })  : start = SimpleVal.ofString(start),
        end = SimpleVal.ofString(end);

  SimpleRangeVal.ofInt({
    required int? start,
    required int? end,
  })  : start = SimpleVal.ofInt(start),
        end = SimpleVal.ofInt(end);

  SimpleRangeVal.ofDouble({
    required double? start,
    required double? end,
  })  : start = SimpleVal.ofDouble(start),
        end = SimpleVal.ofDouble(end);

  /// Whether both `start` and `end` are `null` (treated as an empty range).
  bool get isBothNull => start.value == null && end.value == null;

  /// Whether exactly one endpoint is `null` (invalid for `BETWEEN` predicates).
  bool get isPartiallyNull => (start.value == null) != (end.value == null);

  /// Serializes this range into a 2-element list `[start.value, end.value]`.
  List<dynamic> toList() => [start.value, end.value];

  @override
  List<Object?> get props => [start, end];
}
