part of '../../core.dart';

/// Compact, theme-aware banner indicating that the form is creating a new item
/// or editing a duplicated draft so the user never mistakes it for an existing record.
class _FormCreationModeBanner extends StatelessWidget {
  final bool isDuplicatedDraft;

  const _FormCreationModeBanner({
    required this.isDuplicatedDraft,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final Color backgroundColor = isDuplicatedDraft
        ? colorScheme.tertiaryContainer
        : colorScheme.primaryContainer;
    final Color foregroundColor = isDuplicatedDraft
        ? colorScheme.onTertiaryContainer
        : colorScheme.onPrimaryContainer;
    final Color borderColor = isDuplicatedDraft
        ? colorScheme.tertiary.withValues(alpha: 0.45)
        : colorScheme.primary.withValues(alpha: 0.4);

    final IconData iconData = isDuplicatedDraft
        ? FaIconConstants.formDuplicateIconData
        : FaIconConstants.formCreateIconData;
    final String label =
        isDuplicatedDraft ? 'Duplicated Draft · Unsaved' : 'New Item · Unsaved';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            iconData,
            size: 15,
            color: foregroundColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelMedium?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
