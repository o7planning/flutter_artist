part of '../__quick.dart';

/// Theme-adaptive tile for [WorkspaceSwitcherDialog] using [ColorScheme] tokens
/// and displaying an active-screen indicator dot when matching the current route.
class _WorkspaceSwitcherTile extends StatefulWidget {
  final CatalogItem item;
  final bool isSelected;
  final bool isCurrentScreen;
  final CatalogIconResolver iconResolver;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;

  const _WorkspaceSwitcherTile({
    required this.item,
    required this.isSelected,
    required this.isCurrentScreen,
    required this.iconResolver,
    required this.onTap,
    required this.onTogglePin,
  });

  @override
  State<_WorkspaceSwitcherTile> createState() => _WorkspaceSwitcherTileState();
}

class _WorkspaceSwitcherTileState extends State<_WorkspaceSwitcherTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isPinned =
    FlutterArtist.userWorkspace.isPinned(widget.item.itemKey);

    final Color backgroundColor = widget.isSelected
        ? colorScheme.primaryContainer
        : _hovered
        ? colorScheme.surfaceContainerHigh
        : colorScheme.surfaceContainerLow;

    final Color borderColor = widget.isSelected
        ? colorScheme.primary
        : _hovered
        ? colorScheme.outline
        : colorScheme.outlineVariant;

    final Color textColor = widget.isSelected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: borderColor,
              width: widget.isSelected ? 1.5 : 1,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? colorScheme.primary
                            : colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        widget.iconResolver(widget.item.iconKey,
                            isGroup: false),
                        size: 26,
                        color: widget.isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                    if (widget.isCurrentScreen) ...[
                      const SizedBox(height: 5),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Tooltip(
                  message: isPinned
                      ? 'Keep in memory: ON (Space)'
                      : 'Keep in memory: OFF (Space)',
                  child: GestureDetector(
                    onTap: widget.onTogglePin,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: isPinned
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isPinned
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        isPinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        size: 13,
                        color: isPinned
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
