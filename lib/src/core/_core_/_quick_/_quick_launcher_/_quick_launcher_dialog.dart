part of '../__quick.dart';

/// A borderless, title-free floating HUD launcher with responsive rectangular
/// tiles, transient keyboard-focus caption pill, and [FlutterArtistUiAdapter]
/// tile overrides.
class QuickLauncherDialog extends StatefulWidget {
  final List<QuickLauncherItem> items;

  static const FaDefaultQuickLauncherUiBlueprint _defaultBlueprint =
      FaDefaultQuickLauncherUiBlueprint();

  const QuickLauncherDialog({
    super.key,
    required this.items,
  });

  FaQuickLauncherUiBlueprint get _effectiveBlueprint =>
      FlutterArtist.appConfig.uiAdapter?.quickLauncherUiBlueprint ??
      _defaultBlueprint;

  /// Displays the floating launcher dialog centered on screen.
  static Future<void> show({
    required BuildContext context,
    required List<QuickLauncherItem> items,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: colorScheme.scrim.withValues(alpha: 0.26),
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

  Widget _buildTileForIndex(
    BuildContext context, {
    required int index,
    required double tileWidth,
    required double tileHeight,
    required bool isCompact,
  }) {
    final QuickLauncherItem item = widget.items[index];
    final bool isHighlighted = _highlightedIndex == index;

    void handleHover() {
      if (_highlightedIndex != index) {
        _hintTimer?.cancel();
        setState(() {
          _highlightedIndex = index;
          _showKeyboardHint = false;
        });
      }
    }

    void handleTap() => _triggerItem(index);

    return widget._effectiveBlueprint.buildCommonTile(
          context,
          index: index,
          item: item,
          width: tileWidth,
          height: tileHeight,
          isCompact: isCompact,
          isHighlighted: isHighlighted,
          onHover: handleHover,
          onTap: handleTap,
        ) ??
        QuickLauncherDialog._defaultBlueprint.buildCommonTile(
          context,
          index: index,
          item: item,
          width: tileWidth,
          height: tileHeight,
          isCompact: isCompact,
          isHighlighted: isHighlighted,
          onHover: handleHover,
          onTap: handleTap,
        );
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
                shadowColor: colorScheme.shadow,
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
                          child: _buildTileForIndex(
                            context,
                            index: index,
                            tileWidth: tileWidth,
                            tileHeight: tileHeight,
                            isCompact: isCompact,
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
