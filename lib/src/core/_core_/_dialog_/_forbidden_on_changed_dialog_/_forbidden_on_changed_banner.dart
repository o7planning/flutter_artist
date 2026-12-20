part of '../../core.dart';

/// Compact single-line error bar that replaces a locked [FilterPanel] or
/// Form view whenever forbidden field-level callbacks are found.
///
/// Spans 100% of available width inside bounded layouts and safely shrinks
/// inside unbounded horizontal containers (e.g., a bare [Row]).
class _ForbiddenOnChangedBanner extends StatelessWidget {
  final _ForbiddenOnChangedContext guardContext;
  final List<_ForbiddenOnChangedField> violations;

  const _ForbiddenOnChangedBanner({
    required this.guardContext,
    required this.violations,
  });

  String _buildShortMessage() {
    final int count = violations.length;
    if (count == 1) {
      final _ForbiddenOnChangedField field = violations.first;
      return 'Forbidden ${field.violatedCallbacks.join(', ')}: ${field.fieldName}';
    }
    final Set<String> allCallbacks = <String>{
      for (final _ForbiddenOnChangedField v in violations)
        ...v.violatedCallbacks,
    };
    return 'Forbidden ${allCallbacks.join('/')} ($count fields)';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final String shortMessage = _buildShortMessage();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool hasBoundedWidth = constraints.hasBoundedWidth;

        final Widget messageWidget = Tooltip(
          message: shortMessage,
          child: Text(
            shortMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onError,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        );

        return SizedBox(
          width: hasBoundedWidth ? constraints.maxWidth : null,
          child: Material(
            color: colorScheme.error,
            borderRadius: BorderRadius.circular(4),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize:
                    hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: colorScheme.onError,
                  ),
                  const SizedBox(width: 8),
                  if (hasBoundedWidth)
                    Expanded(child: messageWidget)
                  else
                    Flexible(child: messageWidget),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () {
                      _ForbiddenOnChangedDialog.show(
                        context: context,
                        guardContext: guardContext,
                        violations: violations,
                      );
                    },
                    borderRadius: BorderRadius.circular(3),
                    hoverColor: colorScheme.onError.withValues(alpha: 0.12),
                    splashColor: colorScheme.onError.withValues(alpha: 0.18),
                    highlightColor: colorScheme.onError.withValues(alpha: 0.10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Text(
                        'details',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onError,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          decoration: TextDecoration.underline,
                          decorationColor: colorScheme.onError,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
