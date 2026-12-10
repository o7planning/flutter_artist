part of '../../../core.dart';

/// Floating HUD badge rendered over [BlockItemsView] while the user has an
/// active non-empty Type-Ahead search query.
class _TypeAheadSearchBadge extends StatelessWidget {
  final String query;
  final int activeMatchIndex;
  final int totalMatches;
  final TypeAheadBadgeAlignment alignment;
  final VoidCallback onPreviousMatch;
  final VoidCallback onNextMatch;
  final VoidCallback onClear;

  const _TypeAheadSearchBadge({
    required this.query,
    required this.activeMatchIndex,
    required this.totalMatches,
    required this.alignment,
    required this.onPreviousMatch,
    required this.onNextMatch,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool hasMatches = totalMatches > 0;
    final bool canCycle = totalMatches > 1;

    final Color backgroundColor =
        hasMatches ? colorScheme.inverseSurface : colorScheme.errorContainer;
    final Color foregroundColor = hasMatches
        ? colorScheme.onInverseSurface
        : colorScheme.onErrorContainer;
    final Color borderColor = hasMatches
        ? colorScheme.primary.withValues(alpha: 0.75)
        : colorScheme.error.withValues(alpha: 0.75);

    final String counterText =
        hasMatches ? '${activeMatchIndex + 1}/$totalMatches' : '0/0';

    final Widget badge = Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_rounded,
              size: 14,
              color: foregroundColor.withValues(alpha: 0.85),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                query,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foregroundColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: foregroundColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                counterText,
                style: TextStyle(
                  color: foregroundColor.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (canCycle) ...[
              const SizedBox(width: 2),
              Tooltip(
                message: 'Previous match (↑)',
                child: InkWell(
                  onTap: onPreviousMatch,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 16,
                      color: foregroundColor.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
              Tooltip(
                message: 'Next match (↓)',
                child: InkWell(
                  onTap: onNextMatch,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: foregroundColor.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 2),
            Tooltip(
              message: 'Clear search (Esc)',
              child: InkWell(
                onTap: onClear,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    Icons.close_rounded,
                    size: 13,
                    color: foregroundColor.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return switch (alignment) {
      TypeAheadBadgeAlignment.topLeft => Positioned(
          top: 6,
          left: 6,
          child: badge,
        ),
      TypeAheadBadgeAlignment.topRight => Positioned(
          top: 6,
          right: 6,
          child: badge,
        ),
      TypeAheadBadgeAlignment.bottomLeft => Positioned(
          bottom: 6,
          left: 6,
          child: badge,
        ),
      TypeAheadBadgeAlignment.bottomRight => Positioned(
          bottom: 6,
          right: 6,
          child: badge,
        ),
    };
  }
}
