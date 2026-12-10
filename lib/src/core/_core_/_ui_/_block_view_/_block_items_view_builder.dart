part of '../../core.dart';

class BlockItemsViewBuilder extends _ContextProviderView {
  final Block block;
  final Widget Function(BuildContext context) build;

  @override
  final BlockItemsViewConfig config;

  const BlockItemsViewBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.block,
    BlockItemsViewConfig? config,
    required this.build,
  }) : config = config ?? const BlockItemsViewConfig();

  /// Wraps the findable content of an item (such as a card, list tile, or
  /// primary table cell) so it can be located, scrolled into view, and
  /// highlighted with a top-right indicator dot during keyboard preview
  /// navigation and client-side Type-Ahead search.
  static Widget buildFindableItemContent<ITEM extends Identifiable<Comparable>>(
    BuildContext context, {
    required ITEM item,
    required Widget child,
  }) {
    return _ItemViewUtils.buildFindableItemContent<ITEM>(
      context,
      item: item,
      child: child,
    );
  }

  @override
  State<StatefulWidget> createState() {
    return _BlockItemsViewBuilderState();
  }
}

class _BlockItemsViewBuilderState
    extends _ContextProviderViewState<BlockItemsViewBuilder> {
  final _ItemViewRegistry<Identifiable<Comparable>> _itemViewRegistry =
      _ItemViewRegistry<Identifiable<Comparable>>();

  // Unified preview cursor state:
  // - When `_typeAheadQuery` is empty, the cursor traverses all `block.items`
  //   (clamped at boundaries) and the indicator dot is shown only when the
  //   cursor differs from `block.currentItem`.
  // - When `_typeAheadQuery` is non-empty, the cursor traverses
  //   `_typeAheadMatches` (with wrap-around) and the floating badge is visible.
  String _typeAheadQuery = '';
  List<Identifiable<Comparable>> _typeAheadMatches =
      const <Identifiable<Comparable>>[];
  int _typeAheadMatchIndex = -1;
  Comparable? _previewCursorItemId;
  int _indicatorPulseSeq = 0;
  DateTime? _lastTypeAheadKeystrokeAt;

  List<Comparable> _lastKnownItemIds = const <Comparable>[];
  Comparable? _lastKnownCurrentItemId;

  @override
  void initState() {
    super.initState();
    final Identifiable<Comparable>? initialCurrent = widget.block.currentItem;
    if (initialCurrent != null) {
      _revealItem(initialCurrent, onlyIfNotVisible: true);
    }
  }

  @override
  ContextProviderViewType get type => ContextProviderViewType.blockItemsView;

  @override
  Shelf? _getRelatedModule() {
    return widget.block.shelf;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.blockItemsView;
  }

  @override
  String getUnitName() {
    return widget.block.name;
  }

  @override
  String getWidgetOwnerClassName() {
    return getClassName(widget.block);
  }

  @override
  Block? get featureModel => widget.block;

  @override
  BlockViewContext? get blockViewContext => widget.config.blockViewContext;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  void addWidgetState({required bool isVisible}) {
    widget.block.ui._addBlockContentViewWidgetState(
      widgetState: this,
      isVisible: isVisible,
    );
  }

  @override
  void removeWidgetState() {
    widget.block.ui._removeBlockContentViewWidgetState(
      widgetState: this,
    );
  }

  /// Resolves the item currently targeted by the unified preview cursor.
  Identifiable<Comparable>? get _activePreviewItem {
    if (_typeAheadQuery.isNotEmpty) {
      if (_typeAheadMatches.isEmpty ||
          _typeAheadMatchIndex < 0 ||
          _typeAheadMatchIndex >= _typeAheadMatches.length) {
        return null;
      }
      return _typeAheadMatches[_typeAheadMatchIndex];
    }

    if (_previewCursorItemId == null) {
      return null;
    }
    for (final Identifiable<Comparable> item in widget.block.items) {
      if (item.id == _previewCursorItemId) {
        return item;
      }
    }
    return null;
  }

  /// Returns the item ID that should display the top-right indicator dot.
  /// Hidden when query is empty and the cursor rests on `block.currentItem`.
  Comparable? get _visibleIndicatorDotItemId {
    final Identifiable<Comparable>? previewItem = _activePreviewItem;
    if (previewItem == null) {
      return null;
    }
    if (_typeAheadQuery.isEmpty &&
        previewItem.id == widget.block.currentItem?.id) {
      return null;
    }
    return previewItem.id;
  }

  /// Synchronizes cursor state when `block.items` or `block.currentItem`
  /// changes externally (e.g., after query, mouse tap, or PgUp/PgDn).
  void _syncBlockSnapshotIfChanged() {
    final List<Identifiable<Comparable>> currentItems = widget.block.items;
    final Comparable? currentItemId = widget.block.currentItem?.id;

    bool itemsChanged = currentItems.length != _lastKnownItemIds.length;
    if (!itemsChanged) {
      for (int i = 0; i < currentItems.length; i++) {
        if (currentItems[i].id != _lastKnownItemIds[i]) {
          itemsChanged = true;
          break;
        }
      }
    }

    final bool currentChanged = currentItemId != _lastKnownCurrentItemId;

    if (itemsChanged || currentChanged) {
      _lastKnownItemIds = currentItems
          .map((Identifiable<Comparable> e) => e.id)
          .toList(growable: false);
      _lastKnownCurrentItemId = currentItemId;

      _typeAheadQuery = '';
      _typeAheadMatches = const <Identifiable<Comparable>>[];
      _typeAheadMatchIndex = -1;
      _previewCursorItemId = currentItemId;
      _lastTypeAheadKeystrokeAt = null;
    }
  }

  /// Cancels any active search query or preview offset and snaps the cursor
  /// back to `block.currentItem` (hiding both badge and indicator dot).
  void _resetPreviewToCurrent({bool rebuild = true}) {
    final Comparable? currentItemId = widget.block.currentItem?.id;
    final bool hasChanges = _typeAheadQuery.isNotEmpty ||
        _typeAheadMatches.isNotEmpty ||
        _previewCursorItemId != currentItemId;

    if (!hasChanges) {
      return;
    }

    void apply() {
      _typeAheadQuery = '';
      _typeAheadMatches = const <Identifiable<Comparable>>[];
      _typeAheadMatchIndex = -1;
      _previewCursorItemId = currentItemId;
      _lastTypeAheadKeystrokeAt = null;
    }

    if (rebuild && mounted) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _updateTypeAheadQuery(String nextQuery) {
    final TypeAheadSearchConfig cfg = widget.config.typeAheadConfig;
    if (nextQuery.isEmpty) {
      _resetPreviewToCurrent();
      return;
    }

    final String normalizedNeedle = _TypeAheadMatcher.normalize(
      nextQuery,
      config: cfg,
    );
    final List<String> tokens = cfg.matchMode == TypeAheadMatchMode.allWords
        ? _TypeAheadMatcher.tokenize(normalizedNeedle)
        : const <String>[];

    final List<Identifiable<Comparable>> items = widget.block.items;
    final List<Identifiable<Comparable>> matches = <Identifiable<Comparable>>[];

    for (final Identifiable<Comparable> item in items) {
      final String? rawText = widget.block.getItemSearchText(item);
      if (rawText == null || rawText.isEmpty) {
        continue;
      }
      final String normalizedHaystack = _TypeAheadMatcher.normalize(
        rawText,
        config: cfg,
      );
      if (_TypeAheadMatcher.matches(
        normalizedHaystack: normalizedHaystack,
        normalizedNeedle: normalizedNeedle,
        tokens: tokens,
        matchMode: cfg.matchMode,
      )) {
        matches.add(item);
      }
    }

    final int nextIndex = matches.isNotEmpty ? 0 : -1;
    final Comparable? nextItemId =
        nextIndex >= 0 ? matches[nextIndex].id : null;

    setState(() {
      _typeAheadQuery = nextQuery;
      _typeAheadMatches = matches;
      _typeAheadMatchIndex = nextIndex;
      _previewCursorItemId = nextItemId;
      _indicatorPulseSeq++;
      _lastTypeAheadKeystrokeAt = DateTime.now();
    });

    if (nextIndex >= 0) {
      _revealItem(matches[nextIndex]);
    }
  }

  /// Moves the unified preview cursor by [delta] (`+1` for Down, `-1` for Up):
  /// - Empty query: moves across all `block.items` (clamped at boundaries).
  /// - Active query: cycles across `_typeAheadMatches` (wrap-around), or
  ///   re-pulses the indicator dot when only a single match exists.
  void _movePreviewCursor(int delta) {
    final List<Identifiable<Comparable>> items = widget.block.items;
    if (items.isEmpty) {
      return;
    }

    if (_typeAheadQuery.isNotEmpty) {
      if (_typeAheadMatches.isEmpty) {
        return;
      }
      final int count = _typeAheadMatches.length;
      final int rawIndex = (_typeAheadMatchIndex + delta) % count;
      final int wrappedIndex = rawIndex < 0 ? rawIndex + count : rawIndex;
      final Identifiable<Comparable> target = _typeAheadMatches[wrappedIndex];

      setState(() {
        _typeAheadMatchIndex = wrappedIndex;
        _previewCursorItemId = target.id;
        _indicatorPulseSeq++;
        _lastTypeAheadKeystrokeAt = DateTime.now();
      });

      _revealItem(target);
      return;
    }

    // Empty query: step sequentially through `block.items`, clamped at ends.
    final Comparable? anchorId =
        _previewCursorItemId ?? widget.block.currentItem?.id;
    int currentIndex = -1;
    if (anchorId != null) {
      currentIndex =
          items.indexWhere((Identifiable<Comparable> e) => e.id == anchorId);
    }

    final int targetIndex;
    if (currentIndex < 0) {
      targetIndex = delta > 0 ? 0 : items.length - 1;
    } else {
      targetIndex = (currentIndex + delta).clamp(0, items.length - 1);
    }

    final Identifiable<Comparable> target = items[targetIndex];
    setState(() {
      _previewCursorItemId = target.id;
      _indicatorPulseSeq++;
    });

    _revealItem(target);
  }

  void _scrollToItem(Identifiable<Comparable> item) {
    _revealItem(item, onlyIfNotVisible: true);
  }

  void _revealItem(
    Identifiable<Comparable> item, {
    bool onlyIfNotVisible = false,
  }) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _itemViewRegistry.revealItem(
        targetItem: item,
        allItems: widget.block.items,
        rootContext: context,
        onlyIfNotVisible: onlyIfNotVisible,
      );
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  Future<void> _commitPreviewCursorAsCurrent() async {
    final Identifiable<Comparable>? target = _activePreviewItem;
    if (target == null) {
      _resetPreviewToCurrent();
      return;
    }

    // Dismiss the search badge while keeping `_previewCursorItemId` anchored on
    // `target` so the viewport does not jump back to the previous `currentItem`.
    setState(() {
      _typeAheadQuery = '';
      _typeAheadMatches = const <Identifiable<Comparable>>[];
      _typeAheadMatchIndex = -1;
      _previewCursorItemId = target.id;
      _lastTypeAheadKeystrokeAt = null;
    });

    if (!FlutterArtist.executor.isBusy) {
      await widget.block.refreshItemAndSetAsCurrent(item: target);
    }
  }

  bool _isPrimaryFocusInsideEditableText() {
    final BuildContext? focusContext =
        FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) {
      return false;
    }
    return focusContext.widget is EditableText ||
        focusContext.findAncestorStateOfType<EditableTextState>() != null;
  }

  Future<void> _handleTypeAheadPaste() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final String? rawText = data?.text;
    if (rawText == null || rawText.trim().isEmpty) {
      return;
    }
    final String firstLine = rawText.split(RegExp(r'[\r\n]+')).first.trim();
    if (firstLine.isEmpty) {
      return;
    }
    _updateTypeAheadQuery(firstLine);
  }

  @override
  Widget buildContent(BuildContext context) {
    _syncBlockSnapshotIfChanged();

    final Widget scopedContent = _ItemViewScope<Identifiable<Comparable>>(
      registry: _itemViewRegistry,
      highlightedDotItemId: _visibleIndicatorDotItemId,
      indicatorPulseSeq: _indicatorPulseSeq,
      typeAheadConfig: widget.config.typeAheadConfig,
      child: Builder(
        builder: (BuildContext innerContext) {
          return widget.build(innerContext);
        },
      ),
    );

    // Keep a constant Stack wrapper so toggling `_typeAheadQuery` between empty
    // and non-empty never unmounts or resets the scroll position of `scopedContent`.
    return Stack(
      children: [
        scopedContent,
        if (_typeAheadQuery.isNotEmpty)
          _TypeAheadSearchBadge(
            query: _typeAheadQuery,
            activeMatchIndex: _typeAheadMatchIndex,
            totalMatches: _typeAheadMatches.length,
            alignment: widget.config.typeAheadConfig.badgeAlignment,
            onPreviousMatch: () => _movePreviewCursor(-1),
            onNextMatch: () => _movePreviewCursor(1),
            onClear: () => _resetPreviewToCurrent(),
          ),
      ],
    );
  }

  @override
  KeyEventResult onKeyEvent(FocusNode node, KeyEvent event) {
    final TypeAheadSearchConfig typeAheadConfig = widget.config.typeAheadConfig;
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    final LogicalKeyboardKey key = event.logicalKey;
    final bool hasModifier = keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed;
    final bool isEditableFocused = _isPrimaryFocusInsideEditableText();

    // 1. Unified preview cursor & active Type-Ahead controls.
    if (!isEditableFocused && widget.block.items.isNotEmpty) {
      final bool hasActivePreview =
          _typeAheadQuery.isNotEmpty || _visibleIndicatorDotItemId != null;

      // Esc: clear query and snap preview cursor back to `block.currentItem`.
      if (hasActivePreview &&
          event is KeyDownEvent &&
          key == LogicalKeyboardKey.escape) {
        _resetPreviewToCurrent();
        return KeyEventResult.handled;
      }

      // Enter: commit the previewed/matched item as `block.currentItem`.
      if (hasActivePreview &&
          event is KeyDownEvent &&
          (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.numpadEnter) &&
          !hasModifier) {
        _commitPreviewCursorAsCurrent();
        return KeyEventResult.handled;
      }

      // Backspace / Delete: trim the active Type-Ahead query from right to left.
      if (_typeAheadQuery.isNotEmpty &&
          (event is KeyDownEvent || event is KeyRepeatEvent) &&
          (key == LogicalKeyboardKey.backspace ||
              key == LogicalKeyboardKey.delete) &&
          !hasModifier) {
        final String shortened = _typeAheadQuery.substring(
          0,
          _typeAheadQuery.length - 1,
        );
        _updateTypeAheadQuery(shortened);
        return KeyEventResult.handled;
      }

      // ArrowDown / ArrowUp: move the unified preview cursor (or re-pulse
      // when only a single match exists) without firing `refreshItemAndSetAsCurrent`.
      if ((event is KeyDownEvent || event is KeyRepeatEvent) &&
          !hasModifier &&
          !keyboard.isShiftPressed) {
        if (key == LogicalKeyboardKey.arrowDown) {
          _movePreviewCursor(1);
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowUp) {
          _movePreviewCursor(-1);
          return KeyEventResult.handled;
        }
      }
    }

    // 2. Remaining standard list keys (if any) when not consumed above.
    final KeyEventResult navResult = _ViewFocusUtils.handleBlockItemsKeyEvent(
      block: widget.block,
      event: event,
    );
    if (navResult == KeyEventResult.handled) {
      _resetPreviewToCurrent();
      return KeyEventResult.handled;
    }

    // 3. Mnemonic Shortcuts (PgUp/PgDn immediate item switch, Home/End,
    //    Alt+C/E/D/Q/R, etc.).
    final KeyEventResult mnemonicResult = _BlockMnemonicHandler.handleKeyEvent(
      context: context,
      block: widget.block,
      screenNavigationContext: widget.config.screenNavigationContext,
      event: event,
    );
    if (mnemonicResult == KeyEventResult.handled) {
      if (_typeAheadQuery.isNotEmpty) {
        _resetPreviewToCurrent();
      }
      return KeyEventResult.handled;
    }

    // 4. Client-side Type-Ahead character capture & clipboard paste.
    if (typeAheadConfig.enabled &&
        widget.block.items.isNotEmpty &&
        !isEditableFocused) {
      // Clipboard paste (`Ctrl+V` on Windows/Linux, `Cmd+V` on macOS).
      if (typeAheadConfig.enablePaste &&
          event is KeyDownEvent &&
          key == LogicalKeyboardKey.keyV &&
          _isPrimaryModifierPressed(keyboard) &&
          !keyboard.isShiftPressed &&
          !keyboard.isAltPressed) {
        _handleTypeAheadPaste();
        return KeyEventResult.handled;
      }

      // Printable character input (no Ctrl / Alt / Meta modifiers).
      if ((event is KeyDownEvent || event is KeyRepeatEvent) && !hasModifier) {
        final String? char = event.character;
        if (char != null && char.isNotEmpty && _isPrintableInput(char)) {
          // Ignore a leading space so pressing Space on an idle list does not
          // open a blank search badge, while allowing spaces mid-query for `allWords`.
          if (_typeAheadQuery.isEmpty && char.trim().isEmpty) {
            return KeyEventResult.ignored;
          }

          String baseQuery = _typeAheadQuery;
          final Duration? timeout = typeAheadConfig.autoResetDuration;
          if (timeout != null &&
              _lastTypeAheadKeystrokeAt != null &&
              DateTime.now().difference(_lastTypeAheadKeystrokeAt!) > timeout) {
            baseQuery = '';
          }

          _updateTypeAheadQuery('$baseQuery$char');
          return KeyEventResult.handled;
        }
      }
    }

    return KeyEventResult.ignored;
  }

  static bool _isPrimaryModifierPressed(HardwareKeyboard keyboard) {
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      return keyboard.isMetaPressed && !keyboard.isControlPressed;
    }
    return keyboard.isControlPressed && !keyboard.isMetaPressed;
  }

  static bool _isPrintableInput(String text) {
    final int codeUnit = text.codeUnitAt(0);
    return codeUnit >= 32 && codeUnit != 127;
  }

  @override
  String getDebugLabel() {
    return "BlockItemsView(${widget.block.name})";
  }

  @override
  bool hasError() {
    return widget.block.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
    BuildContext context,
  ) {
    return [
      QuickSuggestionBarUtils.createBlockErrorButton(context, widget.block),
      QuickSuggestionBarUtils.createBlockRequeryButton(context, widget.block),
    ];
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.block.shelf);
  }

  @override
  void executeAfterBuild() {
    // Do nothing.
  }

  @override
  void setBuildingState({required bool isBuilding}) {
    //
  }
}
