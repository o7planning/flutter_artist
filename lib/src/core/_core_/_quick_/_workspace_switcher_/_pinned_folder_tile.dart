part of '../__quick.dart';

/// Theme-adaptive folder tile representing pinned (kept-in-memory) modules.
class _PinnedFolderTile extends StatefulWidget {
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _PinnedFolderTile({
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_PinnedFolderTile> createState() => _PinnedFolderTileState();
}

class _PinnedFolderTileState extends State<_PinnedFolderTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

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
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: widget.isSelected
                        ? colorScheme.primary
                        : colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.folder_rounded,
                    size: 26,
                    color: widget.isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onTertiaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pinned (${widget.count})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: textColor,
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
