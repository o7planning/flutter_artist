part of '../../core.dart';

/// Semantic branch of a criterion or property violating the field-level
/// callback prohibition inside a managed FlutterArtist form container.
enum _OnChangedFieldKind {
  plain,
  opt,
  unknown,
}

/// Identifies whether the violation guard is protecting a [FilterPanel]
/// or a Form view ([BlockFormView], [TaskFormView], [StageFormView]).
enum _OnChangedGuardScope {
  filter,
  form,
}

/// Lightweight metadata resolved by each host (`FilterModel` or `BaseFormModel`)
/// for an individual registered `FormBuilderField`.
final class _OnChangedFieldMeta {
  final _OnChangedFieldKind kind;

  /// Best-effort nullable Dart cast type matching the schema definition
  /// (e.g., `String?`, `CompanyInfo?`, `List<DepartmentInfo>?`).
  final String? castTypeName;

  const _OnChangedFieldMeta({
    required this.kind,
    this.castTypeName,
  });

  const _OnChangedFieldMeta.unknown()
      : kind = _OnChangedFieldKind.unknown,
        castTypeName = null;
}

/// Describes a single `FormBuilderField` that illegally defines one or more
/// forbidden callbacks (`onChanged`, `onSubmitted`, `onEditingComplete`)
/// inside a [FilterPanel] or Form view.
final class _ForbiddenOnChangedField {
  /// `tildeCriterionName` in [FilterPanel], or `propName` in Form views.
  final String fieldName;

  final String widgetTypeName;
  final _OnChangedFieldKind kind;
  final String? castTypeName;

  /// Exact forbidden callback names detected on this field widget.
  final List<String> violatedCallbacks;

  const _ForbiddenOnChangedField({
    required this.fieldName,
    required this.widgetTypeName,
    required this.kind,
    required this.castTypeName,
    required this.violatedCallbacks,
  });

  bool get hasOnChanged => violatedCallbacks.contains('onChanged');

  bool get hasSubmitCallback => violatedCallbacks.any(
        (String name) => name == 'onSubmitted' || name == 'onEditingComplete',
      );

  String targetHookLabel(_ForbiddenOnChangedContext guardContext) =>
      switch (kind) {
        _OnChangedFieldKind.plain => '${guardContext.plainHookName}()',
        _OnChangedFieldKind.opt => '${guardContext.optHookName}()',
        _OnChangedFieldKind.unknown =>
          '${guardContext.plainHookName}() / ${guardContext.optHookName}()',
      };
}

/// Immutable display and snippet metadata shared by [_FieldOnChangedGuard],
/// [_ForbiddenOnChangedBanner], and [_ForbiddenOnChangedDialog].
final class _ForbiddenOnChangedContext {
  final _OnChangedGuardScope scope;
  final String containerLabel;
  final String modelClassName;
  final String modelPathInfo;
  final String fieldKeyLabel;
  final String plainHookName;
  final String optHookName;
  final String schemaMethodName;
  final String disabledReason;
  final String submitGuidance;

  const _ForbiddenOnChangedContext({
    required this.scope,
    required this.containerLabel,
    required this.modelClassName,
    required this.modelPathInfo,
    required this.fieldKeyLabel,
    required this.plainHookName,
    required this.optHookName,
    required this.schemaMethodName,
    required this.disabledReason,
    required this.submitGuidance,
  });

  /// Creates guard metadata for a [FilterPanel] bound to [filterModel].
  factory _ForbiddenOnChangedContext.forFilterPanel({
    required FilterModel filterModel,
  }) {
    return _ForbiddenOnChangedContext(
      scope: _OnChangedGuardScope.filter,
      containerLabel: 'FilterPanel',
      modelClassName: getClassNameWithoutGenerics(filterModel),
      modelPathInfo: filterModel.pathInfo,
      fieldKeyLabel: 'tildeCriterionName',
      plainHookName: 'onPlainTildeCriterionChanged',
      optHookName: 'onOptTildeCriterionChanged',
      schemaMethodName: 'defineFilterModelStructure()',
      disabledReason:
          'This FilterPanel has been disabled because one or more fields '
          'define a forbidden field-level callback (`onChanged`, `onSubmitted`, '
          'or `onEditingComplete`), which bypasses FlutterArtist debouncing, '
          'focus safety, cascade loading, and Draft/Committed synchronization.',
      submitGuidance:
          'Remove `onSubmitted` / `onEditingComplete`. In instant mode, '
          'debounced edits trigger automatically; in explicit mode, trigger '
          'queries from a Search button or mnemonic action.',
    );
  }

  /// Creates guard metadata for a Form view ([BlockFormView], [TaskFormView],
  /// or [StageFormView]) bound to a form model.
  factory _ForbiddenOnChangedContext.forFormView({
    required String containerLabel,
    required String modelClassName,
    required String modelPathInfo,
  }) {
    return _ForbiddenOnChangedContext(
      scope: _OnChangedGuardScope.form,
      containerLabel: containerLabel,
      modelClassName: modelClassName,
      modelPathInfo: modelPathInfo,
      fieldKeyLabel: 'propName',
      plainHookName: 'onPlainPropChanged',
      optHookName: 'onOptPropChanged',
      schemaMethodName: 'defineFormModelStructure()',
      disabledReason:
          'This $containerLabel has been disabled because one or more fields '
          'define a forbidden field-level callback (`onChanged`, `onSubmitted`, '
          'or `onEditingComplete`), which bypasses FlutterArtist focus safety, '
          'cascade loading, dirty tracking, and form execution ordering.',
      submitGuidance:
          'Remove `onSubmitted` / `onEditingComplete`. Pressing Enter does not '
          'advance fields in forms; use TAB (or override `resolveNextFocus()`).',
    );
  }

  String get dialogTitle => 'Forbidden $containerLabel Callbacks';
}
