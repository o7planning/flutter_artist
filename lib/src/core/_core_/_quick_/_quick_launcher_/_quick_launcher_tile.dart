part of '../__quick.dart';

/// Horizontal rectangular action button displaying a keycap shortcut badge,
/// a prominent icon, and a normal-weight label.
class _QuickLauncherTile extends StatelessWidget {
  final int index;
  final QuickLauncherItem item;
  final double width;
  final double height;
  final bool isCompact;
  final bool isHighlighted;
  final VoidCallback onHover;
  final VoidCallback onTap;

  const _QuickLauncherTile({
    required this.index,
    required this.item,
    required this.width,
    required this.height,
    required this.isCompact,
    required this.isHighlighted,
    required this.onHover,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    final Color tileBackground = isHighlighted
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerLow;
    final Color borderColor =
    isHighlighted ? colorScheme.primary : colorScheme.outlineVariant;
    final Color foregroundColor =
    isHighlighted ? colorScheme.onPrimaryContainer : colorScheme.onSurface;

    return Tooltip(
      message: item.tooltip ?? item.label,
      waitDuration: const Duration(milliseconds: 450),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => onHover(),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            width: width,
            height: height,
            padding: EdgeInsets.symmetric(horizontal: isCompact ? 8 : 10),
            decoration: BoxDecoration(
              color: tileBackground,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: borderColor,
                width: isHighlighted ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                if (index < 9) ...[
                  _KeycapBadge(
                    digit: '${index + 1}',
                    isHighlighted: isHighlighted,
                  ),
                  SizedBox(width: isCompact ? 6 : 8),
                ],
                Icon(
                  item.icon,
                  size: isCompact ? 20 : 22,
                  color: isHighlighted
                      ? colorScheme.primary
                      : (item.iconColor ?? foregroundColor),
                ),
                SizedBox(width: isCompact ? 6 : 8),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (isCompact
                        ? theme.textTheme.labelMedium
                        : theme.textTheme.bodyMedium)
                        ?.copyWith(
                      fontWeight: FontWeight.normal,
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
