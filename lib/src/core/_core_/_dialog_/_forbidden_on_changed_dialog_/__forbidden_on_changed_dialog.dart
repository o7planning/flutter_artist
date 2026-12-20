part of '../../core.dart';

/// Dismissible diagnostic dialog listing every field inside a locked
/// [FilterPanel] or Form view that defines a forbidden field-level callback
/// (`onChanged`, `onSubmitted`, `onEditingComplete`), along with a copyable
/// migration snippet when `onChanged` is involved.
class _ForbiddenOnChangedDialog extends StatelessWidget {
  final _ForbiddenOnChangedContext guardContext;
  final List<_ForbiddenOnChangedField> violations;

  const _ForbiddenOnChangedDialog({
    required this.guardContext,
    required this.violations,
  });

  static Future<void> show({
    required BuildContext context,
    required _ForbiddenOnChangedContext guardContext,
    required List<_ForbiddenOnChangedField> violations,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return _ForbiddenOnChangedDialog(
          guardContext: guardContext,
          violations: violations,
        );
      },
    );
  }

  bool get _hasAnyOnChangedViolation => violations.any((v) => v.hasOnChanged);

  String _buildMigrationSnippet() {
    final List<_ForbiddenOnChangedField> plainFields = violations
        .where((v) => v.hasOnChanged && v.kind == _OnChangedFieldKind.plain)
        .toList();
    final List<_ForbiddenOnChangedField> optFields = violations
        .where((v) => v.hasOnChanged && v.kind == _OnChangedFieldKind.opt)
        .toList();

    final StringBuffer buffer = StringBuffer();

    if (guardContext.scope == _OnChangedGuardScope.filter) {
      _appendFilterSnippet(
        buffer,
        plainFields: plainFields,
        optFields: optFields,
      );
    } else {
      _appendFormSnippet(
        buffer,
        plainFields: plainFields,
        optFields: optFields,
      );
    }

    if (buffer.isEmpty) {
      if (!_hasAnyOnChangedViolation) {
        buffer.writeln(
          '// Remove `onSubmitted` / `onEditingComplete` from the listed '
          '${guardContext.containerLabel} fields.',
        );
        buffer.writeln('// ${guardContext.submitGuidance}');
      } else {
        buffer.writeln(
          '// Remove forbidden callbacks from the listed '
          '${guardContext.containerLabel} fields and verify',
        );
        buffer.writeln(
          '// their ${guardContext.fieldKeyLabel}s match '
          '${guardContext.schemaMethodName}.',
        );
      }
    }

    return buffer.toString().trimRight();
  }

  void _appendFilterSnippet(
    StringBuffer buffer, {
    required List<_ForbiddenOnChangedField> plainFields,
    required List<_ForbiddenOnChangedField> optFields,
  }) {
    if (plainFields.isNotEmpty) {
      buffer.writeln('@override');
      buffer.writeln(
        'Future<OnChangeDirective> ${guardContext.plainHookName}({',
      );
      buffer.writeln('  required String tildeCriterionName,');
      buffer.writeln('  required String criterionBaseName,');
      buffer.writeln('  required dynamic oldValue,');
      buffer.writeln('  required dynamic newValue,');
      buffer.writeln('}) async {');
      for (final _ForbiddenOnChangedField field in plainFields) {
        final String castType = field.castTypeName ?? 'dynamic';
        buffer.writeln('  if (tildeCriterionName == "${field.fieldName}") {');
        buffer.writeln('    final value = newValue as $castType;');
        buffer.writeln('    // Handle change for "${field.fieldName}".');
        buffer.writeln('    await queryAll();');
        buffer.writeln('    return OnChangeDirective.stopDefault;');
        buffer.writeln('  }');
      }
      buffer.writeln('  return OnChangeDirective.continueDefault;');
      buffer.writeln('}');
    }

    if (optFields.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln('@override');
      buffer.writeln('Future<OnChangeDirective> ${guardContext.optHookName}({');
      buffer.writeln('  required String tildeCriterionName,');
      buffer.writeln('  required String criterionBaseName,');
      buffer.writeln('  required OptSelectionMode optSelectionMode,');
      buffer.writeln('  required XData? optTildeCriterionXData,');
      buffer.writeln('  required dynamic oldValue,');
      buffer.writeln('  required dynamic newValue,');
      buffer.writeln('}) async {');
      for (final _ForbiddenOnChangedField field in optFields) {
        final String castType = field.castTypeName ?? 'dynamic';
        buffer.writeln('  if (tildeCriterionName == "${field.fieldName}") {');
        buffer.writeln('    final value = newValue as $castType;');
        buffer.writeln('    // Handle change for "${field.fieldName}".');
        buffer.writeln('    await queryAll();');
        buffer.writeln('    return OnChangeDirective.stopDefault;');
        buffer.writeln('  }');
      }
      buffer.writeln('  return OnChangeDirective.continueDefault;');
      buffer.writeln('}');
    }
  }

  void _appendFormSnippet(
    StringBuffer buffer, {
    required List<_ForbiddenOnChangedField> plainFields,
    required List<_ForbiddenOnChangedField> optFields,
  }) {
    if (plainFields.isNotEmpty) {
      buffer.writeln('@override');
      buffer.writeln(
        'Future<OnChangeDirective> ${guardContext.plainHookName}({',
      );
      buffer.writeln('  required String propName,');
      buffer.writeln('  required dynamic oldValue,');
      buffer.writeln('  required dynamic newValue,');
      buffer.writeln('}) async {');
      for (final _ForbiddenOnChangedField field in plainFields) {
        final String castType = field.castTypeName ?? 'dynamic';
        buffer.writeln('  if (propName == "${field.fieldName}") {');
        buffer.writeln('    final value = newValue as $castType;');
        buffer.writeln('    // Handle change for "${field.fieldName}".');
        buffer.writeln('    return OnChangeDirective.continueDefault;');
        buffer.writeln('  }');
      }
      buffer.writeln('  return OnChangeDirective.continueDefault;');
      buffer.writeln('}');
    }

    if (optFields.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln('@override');
      buffer.writeln('Future<OnChangeDirective> ${guardContext.optHookName}({');
      buffer.writeln('  required String propName,');
      buffer.writeln('  required OptSelectionMode optSelectionMode,');
      buffer.writeln('  required XData? optPropXData,');
      buffer.writeln('  required dynamic oldValue,');
      buffer.writeln('  required dynamic newValue,');
      buffer.writeln('}) async {');
      for (final _ForbiddenOnChangedField field in optFields) {
        final String castType = field.castTypeName ?? 'dynamic';
        buffer.writeln('  if (propName == "${field.fieldName}") {');
        buffer.writeln('    final value = newValue as $castType;');
        buffer.writeln('    // Handle change for "${field.fieldName}".');
        buffer.writeln('    return OnChangeDirective.continueDefault;');
        buffer.writeln('  }');
      }
      buffer.writeln('  return OnChangeDirective.continueDefault;');
      buffer.writeln('}');
    }
  }

  String _buildFieldGuidance(_ForbiddenOnChangedField field) {
    final List<String> lines = [];
    if (field.hasOnChanged) {
      if (field.kind == _OnChangedFieldKind.unknown) {
        lines.add(
          'Not registered in ${guardContext.schemaMethodName}. '
          'Remove `onChanged` and verify the field name.',
        );
      } else {
        lines.add(
          'Move `onChanged` logic to ${field.targetHookLabel(guardContext)}',
        );
      }
    }
    if (field.hasSubmitCallback) {
      lines.add(guardContext.submitGuidance);
    }
    return lines.join('\n');
  }

  void _copySnippet(BuildContext context, String snippet) {
    Clipboard.setData(ClipboardData(text: snippet)).then((_) {
      if (!context.mounted) return;
      FlutterArtist.overlayFeedback.showCopiedToast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Size screenSize = MediaQuery.sizeOf(context);
    final String snippet = _buildMigrationSnippet();
    final bool showSnippetSection = _hasAnyOnChangedViolation;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: screenSize.height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              color: colorScheme.error,
              child: Row(
                children: [
                  Icon(
                    Icons.block_rounded,
                    color: colorScheme.onError,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      guardContext.dialogTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onError,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: colorScheme.onError,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Summary notice
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${guardContext.disabledReason}\n\n'
                        'Model: ${guardContext.modelClassName} '
                        '(${guardContext.modelPathInfo})',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Violating fields list
                    Text(
                      'Violating fields (${violations.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final _ForbiddenOnChangedField field in violations)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.errorContainer,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    field.fieldName,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onErrorContainer,
                                    ),
                                  ),
                                ),
                                for (final String cb in field.violatedCallbacks)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.error
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: colorScheme.error
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      cb,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.error,
                                      ),
                                    ),
                                  ),
                                Text(
                                  field.widgetTypeName,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _buildFieldGuidance(field),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (showSnippetSection) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Suggested override in '
                              '${guardContext.modelClassName}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _copySnippet(context, snippet),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SelectableText(
                            snippet,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              height: 1.45,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
