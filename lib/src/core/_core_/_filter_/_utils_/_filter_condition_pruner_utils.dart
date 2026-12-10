part of '../../core.dart';

/// Diagnostic trace entry describing how a condition or group node was
/// pruned, rewritten, unwrapped, or collapsed during field-based AST normalization.
class FilterNormalizationTrace extends Equatable {
  final String nodePath;
  final String action;
  final String reason;

  const FilterNormalizationTrace({
    required this.nodePath,
    required this.action,
    required this.reason,
  });

  @override
  List<Object?> get props => [nodePath, action, reason];

  @override
  String toString() => '[$nodePath] $action: $reason';
}

/// Output produced by normalizing a [FilterConditionGroupVal] tree into its
/// minimal, server-ready field condition representation (`NormalizedFieldBasedJSON`).
class FilterFieldNormalizationResult extends Equatable {
  /// Effective normalized map ready for JSON serialization.
  ///
  /// - Empty `{}` when [isUnfiltered] is `true`.
  /// - `{"operator": "contradiction"}` when [isContradiction] is `true`.
  /// - A single leaf map `{"field": ..., "operator": ..., ...}` or a group map
  ///   `{"connector": ..., "conditions": [...]}` otherwise.
  final Map<String, dynamic> mapData;

  /// `true` when the condition tree collapsed to Boolean `FALSE`
  /// (e.g., an empty criterion with [EmptyConditionPolicy.alwaysFalse] inside an `AND` group).
  final bool isContradiction;

  /// `true` when all conditions were omitted or collapsed to Boolean `TRUE`,
  /// meaning no `WHERE` constraints apply.
  final bool isUnfiltered;

  /// Human-readable audit log of pruning, rewriting, and group-unwrapping steps.
  final List<FilterNormalizationTrace> traces;

  const FilterFieldNormalizationResult({
    required this.mapData,
    required this.isContradiction,
    required this.isUnfiltered,
    this.traces = const [],
  });

  String toJson() => FaMapUtils.toJson(map: mapData);

  @override
  List<Object?> get props => [mapData, isContradiction, isUnfiltered];
}

// -----------------------------------------------------------------------------
// Internal Algebraic Node States
// -----------------------------------------------------------------------------

sealed class _NormalizedAstNode {
  const _NormalizedAstNode();
}

final class _NormalizedExprNode extends _NormalizedAstNode {
  final Map<String, dynamic> data;

  const _NormalizedExprNode(this.data);
}

final class _NormalizedOmittedNode extends _NormalizedAstNode {
  const _NormalizedOmittedNode();
}

final class _NormalizedAlwaysTrueNode extends _NormalizedAstNode {
  const _NormalizedAlwaysTrueNode();
}

final class _NormalizedAlwaysFalseNode extends _NormalizedAstNode {
  const _NormalizedAlwaysFalseNode();
}

// -----------------------------------------------------------------------------
// Stateless Normalizer Utility
// -----------------------------------------------------------------------------

/// Pure utility for normalizing and pruning a [FilterConditionGroupVal] tree
/// into a minimal, server-ready field condition AST (`NormalizedFieldBasedJSON`).
class FilterConditionNormalizerUtils {
  FilterConditionNormalizerUtils._();

  /// Normalizes [rootGroup] bottom-up using Boolean algebra identities and each
  /// leaf's configured [EmptyConditionPolicy].
  static FilterFieldNormalizationResult normalize({
    required FilterConditionGroupVal rootGroup,
    required bool throwIfError,
  }) {
    final List<FilterNormalizationTrace> traces = [];
    final _NormalizedAstNode normalizedRoot = _normalizeGroup(
      group: rootGroup,
      path: rootGroup.groupName,
      throwIfError: throwIfError,
      traces: traces,
    );

    return switch (normalizedRoot) {
      _NormalizedExprNode(:final data) => FilterFieldNormalizationResult(
          mapData: Map<String, dynamic>.unmodifiable(data),
          isContradiction: false,
          isUnfiltered: false,
          traces: List.unmodifiable(traces),
        ),
      _NormalizedOmittedNode() ||
      _NormalizedAlwaysTrueNode() =>
        FilterFieldNormalizationResult(
          mapData: const {},
          isContradiction: false,
          isUnfiltered: true,
          traces: List.unmodifiable(traces),
        ),
      _NormalizedAlwaysFalseNode() => FilterFieldNormalizationResult(
          mapData: const {'operator': 'contradiction'},
          isContradiction: true,
          isUnfiltered: false,
          traces: List.unmodifiable(traces),
        ),
    };
  }

  static _NormalizedAstNode _normalizeGroup({
    required FilterConditionGroupVal group,
    required String path,
    required bool throwIfError,
    required List<FilterNormalizationTrace> traces,
  }) {
    final List<_NormalizedExprNode> activeChildren = [];
    bool hasAnyAlwaysTrue = false;
    bool hasAnyAlwaysFalse = false;

    for (int i = 0; i < group.conditions.length; i++) {
      final IConditionVal child = group.conditions[i];
      final String childPath = child is FilterConditionGroupVal
          ? '$path/${child.groupName}'
          : '$path/${(child as FilterConditionVal).criterionName}[$i]';

      final _NormalizedAstNode normalizedChild = switch (child) {
        FilterConditionVal() => _normalizeLeaf(
            leaf: child,
            path: childPath,
            throwIfError: throwIfError,
            traces: traces,
          ),
        FilterConditionGroupVal() => _normalizeGroup(
            group: child,
            path: childPath,
            throwIfError: throwIfError,
            traces: traces,
          ),
        _ => throw StateError(
            'Unsupported IConditionVal subtype: ${child.runtimeType}',
          ),
      };

      if (group.connector == FilterConnector.and) {
        switch (normalizedChild) {
          case _NormalizedAlwaysFalseNode():
            traces.add(
              FilterNormalizationTrace(
                nodePath: path,
                action: 'COLLAPSE_TO_FALSE',
                reason:
                    "Child at '$childPath' evaluated to FALSE inside an AND group.",
              ),
            );
            return const _NormalizedAlwaysFalseNode();
          case _NormalizedAlwaysTrueNode():
            hasAnyAlwaysTrue = true;
            break;
          case _NormalizedOmittedNode():
            break;
          case _NormalizedExprNode():
            activeChildren.add(normalizedChild);
            break;
        }
      } else {
        // FilterConnector.or
        switch (normalizedChild) {
          case _NormalizedAlwaysTrueNode():
            traces.add(
              FilterNormalizationTrace(
                nodePath: path,
                action: 'COLLAPSE_TO_TRUE',
                reason:
                    "Child at '$childPath' evaluated to TRUE inside an OR group.",
              ),
            );
            return const _NormalizedAlwaysTrueNode();
          case _NormalizedAlwaysFalseNode():
            hasAnyAlwaysFalse = true;
            break;
          case _NormalizedOmittedNode():
            break;
          case _NormalizedExprNode():
            activeChildren.add(normalizedChild);
            break;
        }
      }
    }

    if (activeChildren.isEmpty) {
      if (group.connector == FilterConnector.and && hasAnyAlwaysTrue) {
        return const _NormalizedAlwaysTrueNode();
      }
      if (group.connector == FilterConnector.or && hasAnyAlwaysFalse) {
        return const _NormalizedAlwaysFalseNode();
      }
      traces.add(
        FilterNormalizationTrace(
          nodePath: path,
          action: 'OMIT_EMPTY_GROUP',
          reason: 'All child conditions in group were omitted.',
        ),
      );
      return const _NormalizedOmittedNode();
    }

    if (activeChildren.length == 1) {
      traces.add(
        FilterNormalizationTrace(
          nodePath: path,
          action: 'UNWRAP_SINGLE_CHILD',
          reason:
              'Group reduced to a single active condition; unwrapping redundant wrapper.',
        ),
      );
      return activeChildren.first;
    }

    return _NormalizedExprNode({
      'connector': group.connector.text,
      'conditions': activeChildren.map((e) => e.data).toList(),
    });
  }

  static _NormalizedAstNode _normalizeLeaf({
    required FilterConditionVal leaf,
    required String path,
    required bool throwIfError,
    required List<FilterNormalizationTrace> traces,
  }) {
    final String fieldName = leaf.criterionDef.fieldName;

    // 1. Unary operators (isNull, isNotNull, isEmpty, isEmptyOrNull, etc.)
    // never depend on value emptiness.
    if (leaf.operator.isUnary) {
      return _NormalizedExprNode({
        'field': fieldName,
        'operator': leaf.operator.text,
      });
    }

    // 2. Check raw value emptiness prior to conversion.
    if (_isEmptyValue(leaf.value, treatEmptyAsNull: leaf.treatEmptyAsNull)) {
      return _applyEmptyPolicy(
        leaf: leaf,
        path: path,
        throwIfError: throwIfError,
        traces: traces,
      );
    }

    // 3. Convert raw value to backend field representation.
    dynamic fieldValue;
    try {
      final dynamic rawValue = leaf.value;
      if (rawValue is List) {
        fieldValue =
            rawValue.map((v) => leaf.criterionDef._convert(v)).toList();
      } else {
        fieldValue = leaf.criterionDef._convert(rawValue);
      }
    } catch (e) {
      if (throwIfError) {
        rethrow;
      }
      return _NormalizedExprNode({
        'field': fieldName,
        'operator': leaf.operator.text,
        'value': 'The toFieldValue() method called with error: $e',
      });
    }

    // 4. Re-check emptiness after conversion (e.g., sentinel objects whose ID is null).
    if (_isEmptyValue(fieldValue, treatEmptyAsNull: leaf.treatEmptyAsNull)) {
      return _applyEmptyPolicy(
        leaf: leaf,
        path: path,
        throwIfError: throwIfError,
        traces: traces,
      );
    }

    return _NormalizedExprNode({
      'field': fieldName,
      'operator': leaf.operator.text,
      'value': fieldValue,
    });
  }

  static _NormalizedAstNode _applyEmptyPolicy({
    required FilterConditionVal leaf,
    required String path,
    required bool throwIfError,
    required List<FilterNormalizationTrace> traces,
  }) {
    final String fieldName = leaf.criterionDef.fieldName;

    switch (leaf.emptyPolicy) {
      case EmptyConditionPolicy.omit:
        traces.add(
          FilterNormalizationTrace(
            nodePath: path,
            action: 'OMIT_LEAF',
            reason: "Field '$fieldName' is empty with policy 'omit'.",
          ),
        );
        return const _NormalizedOmittedNode();

      case EmptyConditionPolicy.asIsNull:
        traces.add(
          FilterNormalizationTrace(
            nodePath: path,
            action: 'CONVERT_TO_IS_NULL',
            reason:
                "Field '$fieldName' is empty with policy 'asIsNull'; rewritten to '${FilterOperator.isNull.text}'.",
          ),
        );
        return _NormalizedExprNode({
          'field': fieldName,
          'operator': FilterOperator.isNull.text,
        });

      case EmptyConditionPolicy.asIsEmptyOrNull:
        traces.add(
          FilterNormalizationTrace(
            nodePath: path,
            action: 'CONVERT_TO_IS_EMPTY_OR_NULL',
            reason:
                "Field '$fieldName' is empty with policy 'asIsEmptyOrNull'; rewritten to '${FilterOperator.isEmptyOrNull.text}'.",
          ),
        );
        return _NormalizedExprNode({
          'field': fieldName,
          'operator': FilterOperator.isEmptyOrNull.text,
        });

      case EmptyConditionPolicy.alwaysTrue:
        traces.add(
          FilterNormalizationTrace(
            nodePath: path,
            action: 'EVAL_ALWAYS_TRUE',
            reason: "Field '$fieldName' is empty with policy 'alwaysTrue'.",
          ),
        );
        return const _NormalizedAlwaysTrueNode();

      case EmptyConditionPolicy.alwaysFalse:
        traces.add(
          FilterNormalizationTrace(
            nodePath: path,
            action: 'EVAL_ALWAYS_FALSE',
            reason: "Field '$fieldName' is empty with policy 'alwaysFalse'.",
          ),
        );
        return const _NormalizedAlwaysFalseNode();

      case EmptyConditionPolicy.forbid:
        if (throwIfError) {
          throw FilterConditionEmptyForbiddenError(
            criterionName: leaf.criterionName,
            fieldName: fieldName,
          );
        }
        traces.add(
          FilterNormalizationTrace(
            nodePath: path,
            action: 'FORBID_EMPTY_ERROR',
            reason: "Field '$fieldName' is empty with policy 'forbid'.",
          ),
        );
        return _NormalizedExprNode({
          'field': fieldName,
          'operator': leaf.operator.text,
          'value': null,
          'error': 'Empty value is forbidden (EmptyConditionPolicy.forbid)',
        });
    }
  }

  static bool _isEmptyValue(
    dynamic value, {
    required bool treatEmptyAsNull,
  }) {
    if (value == null) {
      return true;
    }
    if (!treatEmptyAsNull) {
      return false;
    }
    if (value is String) {
      return value.isEmpty;
    }
    if (value is Iterable) {
      return value.isEmpty;
    }
    if (value is Map) {
      return value.isEmpty;
    }
    return false;
  }
}
