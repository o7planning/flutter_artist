part of '../__quick.dart';

/// Floating quick-switcher dialog displaying a `Pinned` folder (when pinned
/// items exist) followed by recently visited [CatalogItem]s, with dynamic
/// column width (up to 5 columns with no trailing right whitespace), active
/// screen indicator, single-step `Esc` navigation out of the folder, and
/// [FlutterArtistUiAdapter] tile overrides.
class WorkspaceSwitcherDialog extends StatefulWidget {
  final AppCatalog catalog;
  final UserWorkspaceState workspaceState;
  final CatalogIconResolver iconResolver;
  final ValueChanged<CatalogItem>? onItemSelected;
  final void Function(CatalogItem item, bool pinned)? onPinToggled;

  static const FaDefaultWorkspaceSwitcherUiBlueprint _defaultBlueprint =
      FaDefaultWorkspaceSwitcherUiBlueprint();

  const WorkspaceSwitcherDialog({
    super.key,
    required this.catalog,
    required this.workspaceState,
    this.iconResolver = defaultCatalogIconResolver,
    this.onItemSelected,
    this.onPinToggled,
  });

  FaWorkspaceSwitcherUiBlueprint get _effectiveBlueprint =>
      FlutterArtist.appConfig.uiAdapter?.workspaceSwitcherUiBlueprint ??
      _defaultBlueprint;

  /// Displays [WorkspaceSwitcherDialog] centered on screen even when there are
  /// no pinned or recent items yet.
  static Future<CatalogItem?> show({
    required BuildContext context,
    AppCatalog? catalog,
    UserWorkspaceState? workspaceState,
    CatalogIconResolver iconResolver = defaultCatalogIconResolver,
    ValueChanged<CatalogItem>? onItemSelected,
    void Function(CatalogItem item, bool pinned)? onPinToggled,
  }) {
    final AppCatalog resolvedCatalog = catalog ??
        FlutterArtist.globalsManager.permittedAppCatalog ??
        AppCatalog.empty();
    final UserWorkspaceState ws = workspaceState ?? FlutterArtist.userWorkspace;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return showDialog<CatalogItem>(
      context: context,
      barrierDismissible: true,
      barrierColor: colorScheme.scrim.withValues(alpha: 0.28),
      builder: (BuildContext dialogContext) {
        return WorkspaceSwitcherDialog(
          catalog: resolvedCatalog,
          workspaceState: ws,
          iconResolver: iconResolver,
          onItemSelected: onItemSelected,
          onPinToggled: onPinToggled,
        );
      },
    );
  }

  @override
  State<WorkspaceSwitcherDialog> createState() =>
      _WorkspaceSwitcherDialogState();
}

class _WorkspaceSwitcherDialogState extends State<WorkspaceSwitcherDialog> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'WorkspaceSwitcherFocus');

  bool _insidePinnedFolder = false;
  List<CatalogItem> _pinnedItems = const [];
  List<CatalogItem> _recentItems = const [];
  List<_SwitcherSlot> _slots = const [];
  String? _currentRoutePath;
  int _selectedIndex = 0;

  static const int _maxColumns = 5;
  static const double _tileSpacing = 10.0;
  static const double _dialogPadding = 14.0;
  static const double _minTileWidth = 136.0;
  static const double _maxTileWidth = 164.0;
  static const double _tileHeight = 134.0;

  @override
  void initState() {
    super.initState();
    widget.workspaceState.addListener(_onWorkspaceChanged);
    _rebuildSlots(
      selectionMode: _SelectionMode.initialSmart,
    );
  }

  @override
  void dispose() {
    widget.workspaceState.removeListener(_onWorkspaceChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onWorkspaceChanged() {
    if (!mounted) return;
    setState(() {
      _rebuildSlots(selectionMode: _SelectionMode.preserveCurrent);
    });
  }

  static String _normalizePath(String rawPath) {
    if (rawPath.trim().isEmpty) return '';
    final String parsed = Uri.tryParse(rawPath)?.path ?? rawPath;
    if (parsed.length > 1 && parsed.endsWith('/')) {
      return parsed.substring(0, parsed.length - 1);
    }
    return parsed;
  }

  String? _resolveActiveScreenRoutePath() {
    final List<RouteKey> routeStack = FlutterArtist.router.stack;
    if (routeStack.isEmpty) return null;

    // Prefer the top-most non-dialog screen route in the router stack.
    for (int i = routeStack.length - 1; i >= 0; i--) {
      final RouteKey entry = routeStack[i];
      if (!entry.isDialog) {
        final String normalized = _normalizePath(entry.path);
        if (normalized.isNotEmpty) return normalized;
      }
    }

    final String fallback = _normalizePath(routeStack.last.path);
    return fallback.isEmpty ? null : fallback;
  }

  bool _isCurrentScreen(CatalogItem item) {
    final String? activePath = _currentRoutePath;
    if (activePath == null || activePath.isEmpty) return false;
    return _normalizePath(item.routeKey) == activePath;
  }

  String? _currentSelectedKey() {
    if (_slots.isEmpty ||
        _selectedIndex < 0 ||
        _selectedIndex >= _slots.length) {
      return null;
    }
    final _SwitcherSlot slot = _slots[_selectedIndex];
    return switch (slot) {
      _PinnedFolderSlot() => '__pinned_folder__',
      _CatalogItemSlot(:final item) => 'item:${item.itemKey}',
    };
  }

  void _rebuildSlots({required _SelectionMode selectionMode}) {
    final String? previousKey = selectionMode == _SelectionMode.preserveCurrent
        ? _currentSelectedKey()
        : null;

    _currentRoutePath = _resolveActiveScreenRoutePath();

    final List<CatalogItem> resolvedPinned =
        widget.workspaceState.resolvePinnedItems(widget.catalog);
    final List<CatalogItem> resolvedRecent =
        widget.workspaceState.resolveRecentItems(widget.catalog);

    // Deduplicate by itemKey so an item never appears more than once.
    final Set<String> seenPinned = <String>{};
    final List<CatalogItem> uniquePinned = <CatalogItem>[];
    for (final CatalogItem item in resolvedPinned) {
      if (seenPinned.add(item.itemKey)) {
        uniquePinned.add(item);
      }
    }

    final Set<String> seenRecent = <String>{};
    final List<CatalogItem> uniqueRecent = <CatalogItem>[];
    for (final CatalogItem item in resolvedRecent) {
      if (seenRecent.add(item.itemKey)) {
        uniqueRecent.add(item);
      }
    }

    _pinnedItems = uniquePinned;
    _recentItems = uniqueRecent;

    // Exit back to root if all pinned items were unpinned while inside the folder.
    if (_insidePinnedFolder && _pinnedItems.isEmpty) {
      _insidePinnedFolder = false;
    }

    if (_insidePinnedFolder) {
      _slots = <_SwitcherSlot>[
        for (final CatalogItem item in _pinnedItems)
          _CatalogItemSlot(item: item),
      ];
    } else {
      _slots = <_SwitcherSlot>[
        if (_pinnedItems.isNotEmpty)
          _PinnedFolderSlot(pinnedCount: _pinnedItems.length),
        for (final CatalogItem item in _recentItems)
          _CatalogItemSlot(item: item),
      ];
    }

    if (_slots.isEmpty) {
      _selectedIndex = 0;
      return;
    }

    switch (selectionMode) {
      case _SelectionMode.preserveCurrent:
        if (previousKey != null) {
          final int idx = _slots.indexWhere((_SwitcherSlot s) {
            return switch (s) {
              _PinnedFolderSlot() => '__pinned_folder__' == previousKey,
              _CatalogItemSlot(:final item) =>
                'item:${item.itemKey}' == previousKey,
            };
          });
          if (idx >= 0) {
            _selectedIndex = idx;
            return;
          }
        }
        _selectedIndex = 0;

      case _SelectionMode.initialSmart:
        // 1. Focus current-screen item if visible at root.
        final int currentIdx = _slots.indexWhere((_SwitcherSlot s) {
          return s is _CatalogItemSlot && _isCurrentScreen(s.item);
        });
        if (currentIdx >= 0) {
          _selectedIndex = currentIdx;
          return;
        }
        // 2. Otherwise focus the Pinned folder if available (index 0).
        final int folderIdx =
            _slots.indexWhere((_SwitcherSlot s) => s is _PinnedFolderSlot);
        if (folderIdx >= 0) {
          _selectedIndex = folderIdx;
          return;
        }
        // 3. Fallback to first available item.
        _selectedIndex = 0;

      case _SelectionMode.enterFolder:
        final int currentInsideIdx = _slots.indexWhere((_SwitcherSlot s) {
          return s is _CatalogItemSlot && _isCurrentScreen(s.item);
        });
        _selectedIndex = currentInsideIdx >= 0 ? currentInsideIdx : 0;

      case _SelectionMode.exitFolder:
        final int folderIdx =
            _slots.indexWhere((_SwitcherSlot s) => s is _PinnedFolderSlot);
        _selectedIndex = folderIdx >= 0 ? folderIdx : 0;
    }
  }

  void _enterPinnedFolder() {
    if (_pinnedItems.isEmpty) return;
    setState(() {
      _insidePinnedFolder = true;
      _rebuildSlots(selectionMode: _SelectionMode.enterFolder);
    });
  }

  bool _exitPinnedFolder() {
    if (!_insidePinnedFolder) return false;
    setState(() {
      _insidePinnedFolder = false;
      _rebuildSlots(selectionMode: _SelectionMode.exitFolder);
    });
    return true;
  }

  void _activateSlot(_SwitcherSlot slot) {
    switch (slot) {
      case _PinnedFolderSlot():
        _enterPinnedFolder();
      case _CatalogItemSlot(:final item):
        widget.onItemSelected?.call(item);
        Navigator.of(context).pop(item);
    }
  }

  void _togglePin(CatalogItem item) {
    final bool nowPinned = widget.workspaceState.togglePin(item.itemKey);
    widget.onPinToggled?.call(item, nowPinned);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      // Step out one level if currently inside the Pinned folder; otherwise close.
      if (_exitPinnedFolder()) {
        return KeyEventResult.handled;
      }
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.f3) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    if (_slots.isEmpty) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.tab) {
      setState(() {
        _selectedIndex = (_selectedIndex + 1) % _slots.length;
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      setState(() {
        _selectedIndex = (_selectedIndex - 1 + _slots.length) % _slots.length;
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.space) {
      final _SwitcherSlot currentSlot = _slots[_selectedIndex];
      if (currentSlot is _CatalogItemSlot) {
        _togglePin(currentSlot.item);
      } else if (currentSlot is _PinnedFolderSlot) {
        _enterPinnedFolder();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _activateSlot(_slots[_selectedIndex]);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  ({int columns, double tileWidth, double dialogWidth}) _computeLayout(
    double screenWidth,
  ) {
    final double outerMargin = screenWidth < 600 ? 16.0 : 24.0;
    final double maxDialogWidth =
        math.max(220.0, screenWidth - outerMargin * 2);
    final double innerMaxWidth =
        math.max(120.0, maxDialogWidth - _dialogPadding * 2);

    final int maxFitColumns =
        ((innerMaxWidth + _tileSpacing) / (_minTileWidth + _tileSpacing))
            .floor();
    final int columns = maxFitColumns.clamp(1, _maxColumns);

    final double rawTileWidth =
        (innerMaxWidth - _tileSpacing * (columns - 1)) / columns;
    final double tileWidth = rawTileWidth.clamp(104.0, _maxTileWidth);
    final double gridWidth = tileWidth * columns + _tileSpacing * (columns - 1);
    final double dialogWidth = gridWidth + _dialogPadding * 2;

    return (
      columns: columns,
      tileWidth: tileWidth,
      dialogWidth: dialogWidth,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Size screenSize = MediaQuery.sizeOf(context);
    final bool isEmpty = _slots.isEmpty;

    final ({int columns, double tileWidth, double dialogWidth}) layout =
        _computeLayout(screenSize.width);

    final double emptyBoxWidth = isEmpty
        ? math.min(
            screenSize.width - 48.0,
            math.max(
                320.0, _minTileWidth * 2 + _tileSpacing + _dialogPadding * 2),
          )
        : layout.dialogWidth;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: emptyBoxWidth,
            maxWidth: emptyBoxWidth,
            maxHeight: isEmpty ? _tileHeight + _dialogPadding * 2 : 540.0,
          ),
          child: Material(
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
              padding: const EdgeInsets.all(_dialogPadding),
              child: isEmpty
                  ? _buildEmptyState(colorScheme)
                  : SingleChildScrollView(
                      child: SizedBox(
                        width: layout.dialogWidth - _dialogPadding * 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeaderRow(colorScheme),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: _tileSpacing,
                              runSpacing: _tileSpacing,
                              children: List.generate(_slots.length, (int idx) {
                                final _SwitcherSlot slot = _slots[idx];
                                final bool isSelected = idx == _selectedIndex;

                                final Widget child = switch (slot) {
                                  _PinnedFolderSlot(:final pinnedCount) =>
                                    _buildFolderTile(
                                      context: context,
                                      index: idx,
                                      pinnedCount: pinnedCount,
                                      isSelected: isSelected,
                                    ),
                                  _CatalogItemSlot(:final item) =>
                                    _buildItemTile(
                                      context: context,
                                      item: item,
                                      index: idx,
                                      isSelected: isSelected,
                                    ),
                                };

                                return SizedBox(
                                  width: layout.tileWidth,
                                  height: _tileHeight,
                                  child: child,
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(ColorScheme colorScheme) {
    if (_insidePinnedFolder) {
      return InkWell(
        onTap: _exitPinnedFolder,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.arrow_back_rounded,
                size: 15,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Pinned (Esc to go back)',
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        Icon(
          Icons.history_rounded,
          size: 15,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          'Workspace',
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildFolderTile({
    required BuildContext context,
    required int index,
    required int pinnedCount,
    required bool isSelected,
  }) {
    void handleActivate() {
      setState(() => _selectedIndex = index);
      _enterPinnedFolder();
    }

    return widget._effectiveBlueprint.buildFolderTile(
          context,
          pinnedCount: pinnedCount,
          isSelected: isSelected,
          onActivate: handleActivate,
        ) ??
        WorkspaceSwitcherDialog._defaultBlueprint.buildFolderTile(
          context,
          pinnedCount: pinnedCount,
          isSelected: isSelected,
          onActivate: handleActivate,
        );
  }

  Widget _buildItemTile({
    required BuildContext context,
    required CatalogItem item,
    required int index,
    required bool isSelected,
  }) {
    final bool isCurrentScreen = _isCurrentScreen(item);
    final bool isPinned = widget.workspaceState.isPinned(item.itemKey);

    void handleActivate() {
      setState(() => _selectedIndex = index);
      _activateSlot(_CatalogItemSlot(item: item));
    }

    void handleTogglePin() {
      setState(() => _selectedIndex = index);
      _togglePin(item);
    }

    return widget._effectiveBlueprint.buildCommonTile(
          context,
          item: item,
          index: index,
          isSelected: isSelected,
          isPinned: isPinned,
          isCurrentScreen: isCurrentScreen,
          iconResolver: widget.iconResolver,
          onActivate: handleActivate,
          onTogglePin: handleTogglePin,
        ) ??
        WorkspaceSwitcherDialog._defaultBlueprint.buildCommonTile(
          context,
          item: item,
          index: index,
          isSelected: isSelected,
          isPinned: isPinned,
          isCurrentScreen: isCurrentScreen,
          iconResolver: widget.iconResolver,
          onActivate: handleActivate,
          onTogglePin: handleTogglePin,
        );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return SizedBox(
      height: _tileHeight,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_toggle_off_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              'No recent or pinned modules',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
