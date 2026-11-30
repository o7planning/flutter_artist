part of '../__quick.dart';

/// Full-screen macOS Launchpad-style modal overlay for browsing, searching,
/// pinning (keep-in-memory), and launching [CatalogItem] destinations, with
/// [FlutterArtistUiAdapter] tile overrides.
class LaunchpadDialog extends StatefulWidget {
  final AppCatalogController controller;
  final CatalogIconResolver iconResolver;
  final double minColumnWidth;
  final double minRowHeight;
  final ValueChanged<CatalogItem>? onItemSelected;
  final void Function(CatalogItem item, bool pinned)? onPinToggled;

  static const FaDefaultLaunchpadUiBlueprint _defaultBlueprint =
      FaDefaultLaunchpadUiBlueprint();

  const LaunchpadDialog({
    super.key,
    required this.controller,
    this.iconResolver = defaultCatalogIconResolver,
    this.minColumnWidth = 148,
    this.minRowHeight = 136,
    this.onItemSelected,
    this.onPinToggled,
  });

  FaLaunchpadUiBlueprint get _effectiveBlueprint =>
      FlutterArtist.appConfig.uiAdapter?.launchpadUiBlueprint ??
      _defaultBlueprint;

  /// Displays the full-screen Launchpad overlay dialog.
  static Future<CatalogItem?> show({
    required BuildContext context,
    required AppCatalog catalog,
    AppCatalogController? controller,
    UserWorkspaceState? workspaceState,
    CatalogIconResolver iconResolver = defaultCatalogIconResolver,
    double minColumnWidth = 148,
    double minRowHeight = 136,
    ValueChanged<CatalogItem>? onItemSelected,
    void Function(CatalogItem item, bool pinned)? onPinToggled,
  }) {
    final bool ownsController = controller == null;
    final AppCatalogController resolvedController = controller ??
        AppCatalogController(
          catalog: catalog,
          workspaceState: workspaceState,
        );

    return showGeneralDialog<CatalogItem>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close Launchpad',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (
        BuildContext dialogContext,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) {
        return LaunchpadDialog(
          controller: resolvedController,
          iconResolver: iconResolver,
          minColumnWidth: minColumnWidth,
          minRowHeight: minRowHeight,
          onItemSelected: onItemSelected,
          onPinToggled: onPinToggled,
        );
      },
      transitionBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.04, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ).whenComplete(() {
      if (ownsController) {
        resolvedController.dispose();
      }
    });
  }

  @override
  State<LaunchpadDialog> createState() => _LaunchpadDialogState();
}

class _LaunchpadDialogState extends State<LaunchpadDialog> {
  final TextEditingController _searchTextController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode(debugLabel: 'LaunchpadSearch');
  final FocusNode _gridFocusNode = FocusNode(debugLabel: 'LaunchpadGrid');
  final FocusNode _closeButtonFocusNode = FocusNode(
    debugLabel: 'LaunchpadCloseButton',
    canRequestFocus: false,
  );
  final PageController _pageController = PageController();

  int _currentPage = 0;
  int _lastCrossAxisCount = 1;
  int _lastItemsPerPage = 1;
  bool _isSyncingSearchText = false;

  AppCatalogController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _searchTextController.text = _controller.searchQuery;
    _controller.addListener(_onControllerChanged);
    _searchFocusNode.addListener(_onFocusChanged);
    _gridFocusNode.addListener(_onFocusChanged);

    // Focus a tile in the grid on initial open so arrow keys work immediately;
    // fall back to the search box when no nodes are available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_controller.currentNodes.isNotEmpty) {
        _focusGrid();
      } else {
        _focusSearch();
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _searchFocusNode.removeListener(_onFocusChanged);
    _gridFocusNode.removeListener(_onFocusChanged);
    _searchTextController.dispose();
    _searchFocusNode.dispose();
    _gridFocusNode.dispose();
    _closeButtonFocusNode.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _setSearchControllerText(String text) {
    final int endOffset = text.length;
    _isSyncingSearchText = true;
    _searchTextController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: endOffset),
      composing: TextRange.empty,
    );
    _isSyncingSearchText = false;
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (_searchTextController.text != _controller.searchQuery) {
      _setSearchControllerText(_controller.searchQuery);
    }

    final List<CatalogNode> nodes = _controller.currentNodes;
    final int totalPages = _computeTotalPages(nodes.length, _lastItemsPerPage);
    if (_currentPage >= totalPages) {
      _currentPage = totalPages - 1;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_currentPage);
      }
    }
    setState(() {});
  }

  int _computeTotalPages(int itemCount, int itemsPerPage) {
    if (itemCount <= 0 || itemsPerPage <= 0) return 1;
    return (itemCount / itemsPerPage).ceil();
  }

  void _goToPage(int page, {bool animate = true}) {
    final int totalPages =
        _computeTotalPages(_controller.currentNodes.length, _lastItemsPerPage);
    final int clamped = page.clamp(0, totalPages - 1);
    if (clamped == _currentPage) return;
    setState(() {
      _currentPage = clamped;
    });
    if (_pageController.hasClients) {
      if (animate) {
        _pageController.animateToPage(
          clamped,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        _pageController.jumpToPage(clamped);
      }
    }
  }

  /// Focuses the grid and ensures a valid node in current nodes is selected.
  void _focusGrid() {
    final List<CatalogNode> nodes = _controller.currentNodes;
    if (nodes.isNotEmpty) {
      final bool hasValidFocus = _controller.focusedNodeId != null &&
          nodes.any((n) => n.nodeId == _controller.focusedNodeId);
      if (!hasValidFocus) {
        final int pageStart = _currentPage * _lastItemsPerPage;
        final int safeIdx = pageStart.clamp(0, nodes.length - 1);
        _controller.setFocusedNodeId(nodes[safeIdx].nodeId);
      }
    }
    _gridFocusNode.requestFocus();
  }

  /// Focuses the search TextField.
  void _focusSearch() {
    _searchFocusNode.requestFocus();
  }

  void _activateNode(CatalogNode node) {
    switch (node) {
      case CatalogGroupNode(:final group):
        _controller.openGroup(group);
        _goToPage(0, animate: false);
        _focusGrid();
      case CatalogItemNode(:final item):
        widget.onItemSelected?.call(item);
        Navigator.of(context).pop(item);
    }
  }

  void _togglePinForItem(CatalogItem item) {
    final bool nowPinned = _controller.togglePin(item);
    widget.onPinToggled?.call(item, nowPinned);
  }

  CatalogNode? _findFocusedNode(List<CatalogNode> nodes) {
    if (nodes.isEmpty) return null;
    final String? id = _controller.focusedNodeId;
    if (id != null) {
      for (final CatalogNode n in nodes) {
        if (n.nodeId == id) return n;
      }
    }
    return nodes.first;
  }

  void _moveGridSelection(int delta) {
    final List<CatalogNode> nodes = _controller.currentNodes;
    if (nodes.isEmpty) return;

    int currentIndex = 0;
    final String? focusedId = _controller.focusedNodeId;
    if (focusedId != null) {
      final int found = nodes.indexWhere((n) => n.nodeId == focusedId);
      if (found >= 0) currentIndex = found;
    }

    final int nextIndex = (currentIndex + delta).clamp(0, nodes.length - 1);
    if (nextIndex == currentIndex) return;

    _controller.setFocusedNodeId(nodes[nextIndex].nodeId);
    final int targetPage = nextIndex ~/ _lastItemsPerPage;
    if (targetPage != _currentPage) {
      _goToPage(targetPage);
    }
  }

  void _handleEscapeKey() {
    if (_controller.isSearching) {
      _controller.clearSearch();
      _goToPage(0, animate: false);
      _focusSearch();
      return;
    }
    if (_controller.closeCurrentGroup()) {
      _goToPage(0, animate: false);
      _focusGrid();
      return;
    }
    Navigator.of(context).pop();
  }

  KeyEventResult _handleSearchKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.tab) {
      if (_controller.currentNodes.isNotEmpty) {
        _focusGrid();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _handleEscapeKey();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_controller.currentNodes.isNotEmpty) {
        _focusGrid();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final CatalogNode? focused = _findFocusedNode(_controller.currentNodes);
      if (focused != null) {
        _activateNode(focused);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleGridKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.tab) {
      _focusSearch();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _handleEscapeKey();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _moveGridSelection(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _moveGridSelection(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveGridSelection(_lastCrossAxisCount);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final List<CatalogNode> nodes = _controller.currentNodes;
      final int currentIndex = nodes.indexWhere(
        (n) => n.nodeId == _controller.focusedNodeId,
      );
      if (currentIndex < _lastCrossAxisCount) {
        _focusSearch();
      } else {
        _moveGridSelection(-_lastCrossAxisCount);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageDown) {
      _goToPage(_currentPage + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageUp) {
      _goToPage(_currentPage - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      final CatalogNode? focused = _findFocusedNode(_controller.currentNodes);
      if (focused is CatalogItemNode) {
        _togglePinForItem(focused.item);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final CatalogNode? focused = _findFocusedNode(_controller.currentNodes);
      if (focused != null) {
        _activateNode(focused);
      }
      return KeyEventResult.handled;
    }

    // Redirect printable character typing into the search field and place the
    // caret at the end after focus gain completes on web/desktop.
    final String? char = event.character;
    if (char != null &&
        char.isNotEmpty &&
        char.trim().isNotEmpty &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isAltPressed) {
      _controller.setSearchQuery(_controller.searchQuery + char);
      _goToPage(0, animate: false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focusSearch();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _setSearchControllerText(_searchTextController.text);
        });
      });
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final List<CatalogNode> nodes = _controller.currentNodes;

    return Material(
      type: MaterialType.transparency,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => Navigator.of(context).pop(),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
              child: Column(
                children: [
                  _buildTopBar(context),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Focus(
                      focusNode: _gridFocusNode,
                      onKeyEvent: _handleGridKeyEvent,
                      child: nodes.isEmpty
                          ? _buildEmptyState()
                          : _buildPagedGrid(nodes),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildBottomBar(nodes.length),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return GestureDetector(
      // Prevent taps inside the top bar from dismissing the dialog.
      onTap: () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const SizedBox(width: 40),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Focus(
                      onKeyEvent: _handleSearchKeyEvent,
                      child: TextField(
                        controller: _searchTextController,
                        focusNode: _searchFocusNode,
                        onChanged: (String value) {
                          if (_isSyncingSearchText) return;
                          _controller.setSearchQuery(value);
                          _goToPage(0, animate: false);
                        },
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        cursorColor: Colors.white,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Search modules...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                          suffixIcon: _controller.isSearching
                              ? ExcludeFocus(
                                  child: IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color:
                                          Colors.white.withValues(alpha: 0.75),
                                    ),
                                    onPressed: () {
                                      _controller.clearSearch();
                                      _goToPage(0, animate: false);
                                      _focusSearch();
                                    },
                                  ),
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.14),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.65),
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Excluded from focus traversal so Tab only alternates between
              // the Search TextField and the Launchpad grid.
              ExcludeFocus(
                child: Tooltip(
                  message: 'Close (Esc)',
                  child: IconButton(
                    focusNode: _closeButtonFocusNode,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!_controller.isSearching &&
              _controller.groupStack.isNotEmpty) ...[
            const SizedBox(height: 12),
            ExcludeFocus(child: _buildBreadcrumbBar()),
          ],
        ],
      ),
    );
  }

  Widget _buildBreadcrumbBar() {
    final List<CatalogGroup> stack = _controller.groupStack;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () {
              _controller.navigateToBreadcrumb(null);
              _goToPage(0, animate: false);
              _focusGrid();
            },
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.apps_rounded, size: 15, color: Colors.white70),
                  SizedBox(width: 4),
                  Text(
                    'All Modules',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
          for (int i = 0; i < stack.length; i++) ...[
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: Colors.white54,
            ),
            InkWell(
              onTap: i == stack.length - 1
                  ? null
                  : () {
                      _controller.navigateToBreadcrumb(stack[i]);
                      _goToPage(0, animate: false);
                      _focusGrid();
                    },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  stack[i].title,
                  style: TextStyle(
                    color:
                        i == stack.length - 1 ? Colors.white : Colors.white70,
                    fontWeight: i == stack.length - 1
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _selectAndFocusNode(CatalogNode node) {
    _controller.setFocusedNodeId(node.nodeId);
    _focusGrid();
  }

  Widget _buildTileForNode(
    BuildContext context,
    CatalogNode node,
    bool isSelected,
  ) {
    final FaLaunchpadUiBlueprint blueprint = widget._effectiveBlueprint;

    return switch (node) {
      CatalogGroupNode(:final group) => blueprint.buildFolderTile(
            context,
            catalog: _controller.catalog,
            group: group,
            isSelected: isSelected,
            iconResolver: widget.iconResolver,
            onActivate: () {
              _selectAndFocusNode(node);
              _activateNode(node);
            },
          ) ??
          LaunchpadDialog._defaultBlueprint.buildFolderTile(
            context,
            catalog: _controller.catalog,
            group: group,
            isSelected: isSelected,
            iconResolver: widget.iconResolver,
            onActivate: () {
              _selectAndFocusNode(node);
              _activateNode(node);
            },
          ),
      CatalogItemNode(:final item) => blueprint.buildCommonTile(
            context,
            catalog: _controller.catalog,
            item: item,
            isSelected: isSelected,
            isPinned: _controller.isPinned(item.itemKey),
            iconResolver: widget.iconResolver,
            onActivate: () {
              _selectAndFocusNode(node);
              _activateNode(node);
            },
            onTogglePin: () {
              _selectAndFocusNode(node);
              _togglePinForItem(item);
            },
          ) ??
          LaunchpadDialog._defaultBlueprint.buildCommonTile(
            context,
            catalog: _controller.catalog,
            item: item,
            isSelected: isSelected,
            isPinned: _controller.isPinned(item.itemKey),
            iconResolver: widget.iconResolver,
            onActivate: () {
              _selectAndFocusNode(node);
              _activateNode(node);
            },
            onTogglePin: () {
              _selectAndFocusNode(node);
              _togglePinForItem(item);
            },
          ),
    };
  }

  Widget _buildPagedGrid(List<CatalogNode> nodes) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxWidth = constraints.maxWidth;
        final double maxHeight = constraints.maxHeight;

        const double spacing = 16.0;
        final int crossAxisCount =
            ((maxWidth + spacing) / (widget.minColumnWidth + spacing))
                .floor()
                .clamp(1, 12);
        final int rowCount =
            ((maxHeight + spacing) / (widget.minRowHeight + spacing))
                .floor()
                .clamp(1, 8);
        final int itemsPerPage = math.max(1, crossAxisCount * rowCount);

        _lastCrossAxisCount = crossAxisCount;
        _lastItemsPerPage = itemsPerPage;

        final int totalPages = _computeTotalPages(nodes.length, itemsPerPage);
        final int safeCurrentPage = _currentPage.clamp(0, totalPages - 1);

        final double cellWidth =
            (maxWidth - spacing * (crossAxisCount - 1)) / crossAxisCount;
        final double cellHeight =
            (maxHeight - spacing * (rowCount - 1)) / rowCount;

        return PageView.builder(
          controller: _pageController,
          itemCount: totalPages,
          onPageChanged: (int page) {
            setState(() {
              _currentPage = page;
            });
            final int firstIndexOnPage = page * itemsPerPage;
            if (firstIndexOnPage < nodes.length) {
              _controller.setFocusedNodeId(nodes[firstIndexOnPage].nodeId);
            }
          },
          itemBuilder: (BuildContext context, int pageIndex) {
            final int start = pageIndex * itemsPerPage;
            final int end = math.min(start + itemsPerPage, nodes.length);
            final List<CatalogNode> pageNodes = nodes.sublist(start, end);

            return Align(
              alignment: Alignment.topLeft,
              child: Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: pageNodes.map((CatalogNode node) {
                  final bool isSelected = pageIndex == safeCurrentPage &&
                      _controller.focusedNodeId == node.nodeId;
                  return SizedBox(
                    width: cellWidth,
                    height: cellHeight,
                    child: _buildTileForNode(context, node, isSelected),
                  );
                }).toList(),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: Colors.white.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 10),
          Text(
            'No matching modules found',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(int totalNodes) {
    final int totalPages = _computeTotalPages(totalNodes, _lastItemsPerPage);
    final int safePage = _currentPage.clamp(0, totalPages - 1);

    return ExcludeFocus(
      child: GestureDetector(
        onTap: () {},
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (totalPages > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(totalPages, (int index) {
                  final bool active = index == safePage;
                  return GestureDetector(
                    onTap: () {
                      _goToPage(index);
                      _focusGrid();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: active ? 10 : 8,
                      height: active ? 10 : 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  );
                }),
              ),
            const SizedBox(height: 10),
            Text(
              'Tab: Search / Grid  •  Arrows: Move  •  Enter: Open  •  Space: Keep in Memory  •  Esc: Back / Close',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
