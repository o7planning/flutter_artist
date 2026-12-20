part of '../core.dart';

/// Stateless detector and reporter for forbidden field-level callbacks
/// (`onChanged`, `onSubmitted`, `onEditingComplete`) shared by [FilterPanel]
/// and Form views.
final class _FieldOnChangedGuard {
  const _FieldOnChangedGuard._();

  static const List<String> _forbiddenCallbackNames = <String>[
    'onChanged',
    'onSubmitted',
    'onEditingComplete',
  ];

  /// Inspects all currently mounted [FormBuilderField]s inside [formState]
  /// and returns every field whose widget exposes any non-null forbidden callback.
  static List<_ForbiddenOnChangedField> detectViolations({
    required FormBuilderState formState,
    required _OnChangedFieldMeta Function(String fieldName) resolveFieldMeta,
  }) {
    final List<_ForbiddenOnChangedField> violations = [];

    for (final MapEntry<String, FormBuilderFieldState<dynamic, dynamic>> entry
        in formState.fields.entries) {
      final dynamic fieldWidget = entry.value.widget;
      final List<String> violatedCallbacks = [];

      for (final String callbackName in _forbiddenCallbackNames) {
        if (_hasNonNullCallback(fieldWidget, callbackName)) {
          violatedCallbacks.add(callbackName);
        }
      }

      if (violatedCallbacks.isNotEmpty) {
        final _OnChangedFieldMeta meta = resolveFieldMeta(entry.key);
        violations.add(
          _ForbiddenOnChangedField(
            fieldName: entry.key,
            widgetTypeName: getClassNameWithoutGenerics(fieldWidget),
            kind: meta.kind,
            castTypeName: meta.castTypeName,
            violatedCallbacks: List.unmodifiable(violatedCallbacks),
          ),
        );
      }
    }

    return List.unmodifiable(violations);
  }

  static bool _hasNonNullCallback(dynamic fieldWidget, String callbackName) {
    try {
      final dynamic callback = switch (callbackName) {
        'onChanged' => fieldWidget.onChanged,
        'onSubmitted' => fieldWidget.onSubmitted,
        'onEditingComplete' => fieldWidget.onEditingComplete,
        _ => null,
      };
      return callback != null;
    } on NoSuchMethodError {
      // Field widget does not expose this callback property.
      return false;
    }
  }

  /// Reports detected violations via [FlutterError.reportError] so debug
  /// consoles and automated tests catch the error immediately.
  static void reportViolations({
    required _ForbiddenOnChangedContext guardContext,
    required List<_ForbiddenOnChangedField> violations,
  }) {
    final String fieldList = violations
        .map(
          (v) =>
              '${v.fieldName} (${v.widgetTypeName}: ${v.violatedCallbacks.join(', ')})',
        )
        .join(', ');

    FlutterError.reportError(
      FlutterErrorDetails(
        exception: DevError(
          errorMessage: 'Forbidden field-level callback(s) detected in '
              '${guardContext.containerLabel} of '
              '${guardContext.modelClassName} '
              '(${guardContext.modelPathInfo}): [$fieldList]. '
              'Move change handling to `${guardContext.plainHookName}()` / '
              '`${guardContext.optHookName}()` and remove `onSubmitted` / '
              '`onEditingComplete` from ${guardContext.containerLabel} fields.',
        ),
        library: 'flutter_artist',
        context: ErrorDescription(
          'while validating ${guardContext.containerLabel} fields for '
          '${guardContext.modelClassName}',
        ),
      ),
    );
  }
}
