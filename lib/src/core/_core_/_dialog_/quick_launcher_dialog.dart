import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Represents a single rectangular action tile inside [QuickLauncherDialog].
class QuickLauncherItem {
  /// Icon displayed on the left side of the rectangular tile.
  final IconData icon;

  /// Short label displayed next to the icon.
  final String label;

  /// Optional full description shown on hover tooltip and keyboard highlight.
  final String? tooltip;

  /// Optional custom accent color for the icon when idle.
  final Color? iconColor;

  /// Callback invoked immediately after the launcher dialog closes.
  final VoidCallback onSelected;

  const QuickLauncherItem({
    required this.icon,
    required this.label,
    required this.onSelected,
    this.tooltip,
    this.iconColor,
  });
}

/// A borderless, title-free floating HUD launcher with responsive rectangular
/// tiles and transient keyboard-focus caption pill.
class QuickLauncherDialog extends StatefulWidget {
  final List<QuickLauncherItem> items;

  const QuickLauncherDialog({
    super.key,
    required this.items,
  });

  /// Displays the floating launcher dialog centered on screen.
  static Future<void> show({
    required BuildContext context,
    required List<QuickLauncherItem> items,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black26,
      builder: (dialogContext) {
        return QuickLauncherDialog(items: items);
      },
    );
  }

  @override
  State<QuickLauncherDialog> createState() => _QuickLauncherDialogState();
}

class _QuickLauncherDialogState extends State<QuickLauncherDialog> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'QuickLauncherFocus');
  int _highlightedIndex = 0;
  int _currentColumns = 1;

  bool _showKeyboardHint = false;
  Timer? _hintTimer;
  late List<LayerLink> _tileLinks;

  static final List<LogicalKeyboardKey> _digitKeys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  static final List<LogicalKeyboardKey> _numpadKeys = [
    LogicalKeyboardKey.numpad1,
    LogicalKeyboardKey.numpad2,
    LogicalKeyboardKey.numpad3,
    LogicalKeyboardKey.numpad4,
    LogicalKeyboardKey.numpad5,
    LogicalKeyboardKey.numpad6,
    LogicalKeyboardKey.numpad7,
    LogicalKeyboardKey.numpad8,
    LogicalKeyboardKey.numpad9,
  ];

  @override
  void initState() {
    super.initState();
    _tileLinks = List.generate(widget.items.length, (_) => LayerLink());
    if (widget.items.isNotEmpty) {
      _triggerKeyboardHint();
    }
  }

  @override
  void didUpdateWidget(covariant QuickLauncherDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _tileLinks = List.generate(widget.items.length, (_) => LayerLink());
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _triggerKeyboardHint() {
    _hintTimer?.cancel();
    setState(() {
      _showKeyboardHint = true;
    });
    _hintTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _showKeyboardHint = false;
        });
      }
    });
  }

  void _setHighlightedByKeyboard(int newIndex) {
    setState(() {
      _highlightedIndex = newIndex;
    });
    _triggerKeyboardHint();
  }

  void _triggerItem(int index) {
    if (index < 0 || index >= widget.items.length) return;
    final QuickLauncherItem item = widget.items[index];

    // Close the launcher first so subsequent dialogs receive clean focus.
    Navigator.of(context).pop();
    item.onSelected();
  }

  int _resolveColumns(double screenWidth, int itemCount) {
    if (itemCount <= 0) return 1;

    int maxCols;
    if (screenWidth >= 820) {
      maxCols = 5;
    } else if (screenWidth >= 600) {
      maxCols = 4;
    } else {
      maxCols = 3;
    }

    return math.min(maxCols, itemCount);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final int count = widget.items.length;
    if (count == 0) return KeyEventResult.ignored;

    final LogicalKeyboardKey key = event.logicalKey;

    // Dismiss on Escape or F1 toggle.
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.f1) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    // Direct activation via number keys 1..9 (top row or numpad).
    for (int i = 0; i < count && i < 9; i++) {
      if (key == _digitKeys[i] || key == _numpadKeys[i]) {
        _triggerItem(i);
        return KeyEventResult.handled;
      }
    }

    // Horizontal and grid traversal.
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.tab) {
      _setHighlightedByKeyboard((_highlightedIndex + 1) % count);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      _setHighlightedByKeyboard((_highlightedIndex - 1 + count) % count);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      final int next = _highlightedIndex + _currentColumns;
      _setHighlightedByKeyboard(
        next < count ? next : (_highlightedIndex % _currentColumns),
      );
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      final int prev = _highlightedIndex - _currentColumns;
      if (prev >= 0) {
        _setHighlightedByKeyboard(prev);
      } else {
        final int col = _highlightedIndex % _currentColumns;
        final int lastRowStart =
            ((count - 1) ~/ _currentColumns) * _currentColumns;
        _setHighlightedByKeyboard(math.min(lastRowStart + col, count - 1));
      }
      return KeyEventResult.handled;
    }

    // Activate currently highlighted tile.
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      _triggerItem(_highlightedIndex);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Size screenSize = MediaQuery.sizeOf(context);
    final bool isCompact = screenSize.width < 600;

    final int columns = _resolveColumns(screenSize.width, widget.items.length);
    _currentColumns = columns;

    final double spacing = isCompact ? 8 : 10;
    final double dialogPadding = isCompact ? 10 : 14;
    final double horizontalMargin = isCompact ? 12 : 24;

    final double maxInnerWidth = math.max(
      240,
      screenSize.width - (horizontalMargin * 2) - (dialogPadding * 2),
    );
    final double tileWidth = math.min(
      isCompact ? 136 : 172,
      (maxInnerWidth - spacing * (columns - 1)) / columns,
    );
    final double tileHeight = isCompact ? 48 : 54;

    final QuickLauncherItem? activeItem =
        widget.items.isNotEmpty && _highlightedIndex < widget.items.length
            ? widget.items[_highlightedIndex]
            : null;
    final String activeCaption =
        activeItem != null ? (activeItem.tooltip ?? activeItem.label) : '';

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: colorScheme.surface,
                elevation: 12,
                shadowColor: Colors.black45,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: colorScheme.outlineVariant,
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(dialogPadding),
                  child: SizedBox(
                    width: tileWidth * columns + spacing * (columns - 1),
                    child: Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: List.generate(widget.items.length, (index) {
                        return CompositedTransformTarget(
                          link: _tileLinks[index],
                          child: _QuickLauncherTile(
                            index: index,
                            item: widget.items[index],
                            width: tileWidth,
                            height: tileHeight,
                            isCompact: isCompact,
                            isHighlighted: _highlightedIndex == index,
                            onHover: () {
                              if (_highlightedIndex != index) {
                                _hintTimer?.cancel();
                                setState(() {
                                  _highlightedIndex = index;
                                  _showKeyboardHint = false;
                                });
                              }
                            },
                            onTap: () => _triggerItem(index),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
              // Transient caption badge anchored to the bottom-right of the keyboard-focused tile
              if (activeItem != null && _highlightedIndex < _tileLinks.length)
                CompositedTransformFollower(
                  link: _tileLinks[_highlightedIndex],
                  showWhenUnlinked: false,
                  targetAnchor: Alignment.bottomRight,
                  followerAnchor: Alignment.topRight,
                  offset: const Offset(0, 6),
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _showKeyboardHint ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      child: Material(
                        color: colorScheme.inverseSurface,
                        elevation: 6,
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            activeCaption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.normal,
                              color: colorScheme.onInverseSurface,
                            ),
                          ),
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

/// Small keycap indicator mimicking a physical keyboard key.
class _KeycapBadge extends StatelessWidget {
  final String digit;
  final bool isHighlighted;

  const _KeycapBadge({
    required this.digit,
    required this.isHighlighted,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isHighlighted
            ? colorScheme.primary
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color:
              isHighlighted ? colorScheme.primary : colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: Text(
        digit,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          fontFamily: 'monospace',
          height: 1.0,
          color: isHighlighted
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
