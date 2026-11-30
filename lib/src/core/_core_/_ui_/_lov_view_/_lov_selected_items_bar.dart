part of '../../core.dart';

/// First-class reactive bar displaying the currently selected items of a [LovModel]
/// in a horizontally scrollable chip strip.
///
/// Participates in [RegionTraversalUtils] (`Ctrl/Alt + \``) and refreshes automatically
/// through [_LovUiComponents] whenever selection or query state changes.
class LovSelectedItemsBar<ITEM extends Identifiable<Comparable>>
    extends _ContextProviderView {
  final LovModel lovModel;

  /// Formats an [ITEM] into its chip label. Falls back to `item.toString()`.
  final String Function(ITEM item)? itemToString;

  final LovSelectedItemsBarStyle style;

  @override
  final LovSelectedItemsBarConfig config;

  const LovSelectedItemsBar({
    super.key,
    required super.ownerClassInstance,
    super.description = '',
    required this.lovModel,
    this.itemToString,
    this.style = const LovSelectedItemsBarStyle(),
    this.config = const LovSelectedItemsBarConfig(),
  });

  @override
  State<StatefulWidget> createState() => _LovSelectedItemsBarState<ITEM>();
}

class _LovSelectedItemsBarState<ITEM extends Identifiable<Comparable>>
    extends _ContextProviderViewState<LovSelectedItemsBar<ITEM>> {
  final ScrollController _scrollController = ScrollController();
  final Map<Comparable, GlobalKey> _chipKeys = {};
  int _focusedIndex = 0;

  @override
  ContextProviderViewType get type =>
      ContextProviderViewType.lovSelectedItemsBar;

  @override
  Shelf? _getRelatedModule() => widget.lovModel.shelf;

  @override
  FocusRegionType getRegionType() => FocusRegionType.lovSelectedItemsBar;

  @override
  String getUnitName() => widget.lovModel.name;

  @override
  String getWidgetOwnerClassName() => getClassName(widget.lovModel);


  @override
  FeatureModel? get featureModel => null;

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  void addWidgetState({required bool isVisible}) {
    widget.lovModel.ui._addSelectedItemsBarWidgetState(
      widgetState: this,
      isVisible: isVisible,
    );
  }

  @override
  void removeWidgetState() {
    widget.lovModel.ui._removeSelectedItemsBarWidgetState(
      widgetState: this,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatItem(ITEM item) {
    return widget.itemToString != null
        ? widget.itemToString!(item)
        : item.toString();
  }

  GlobalKey _keyForItem(ITEM item) {
    return _chipKeys.putIfAbsent(item.id, () => GlobalKey());
  }

  void _scrollFocusedChipIntoView(List<ITEM> selectedItems) {
    if (selectedItems.isEmpty) return;
    final int clampedIndex = _focusedIndex.clamp(0, selectedItems.length - 1);
    final GlobalKey? chipKey = _chipKeys[selectedItems[clampedIndex].id];
    final BuildContext? chipContext = chipKey?.currentContext;
    if (chipContext != null && chipContext.mounted) {
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _removeAtIndex(List<ITEM> selectedItems, int index) {
    if (index < 0 || index >= selectedItems.length) return;
    final ITEM target = selectedItems[index];
    widget.lovModel.setSelectedItem(target, selected: false);

    final int newCount = widget.lovModel.selectedCount;
    if (newCount == 0) {
      _focusedIndex = 0;
    } else if (_focusedIndex >= newCount) {
      _focusedIndex = newCount - 1;
    }

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final List<ITEM> updated =
        widget.lovModel.selectedItems.cast<ITEM>().toList();
        _scrollFocusedChipIntoView(updated);
      }
    });
  }

  @override
  KeyEventResult onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final List<ITEM> selectedItems =
    widget.lovModel.selectedItems.cast<ITEM>().toList();
    if (selectedItems.isEmpty) {
      return KeyEventResult.ignored;
    }

    final LogicalKeyboardKey key = event.logicalKey;
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;

    // 1. Horizontal chip navigation: Left / Right / Home / End
    if (key == LogicalKeyboardKey.arrowRight) {
      final int nextIndex =
      (_focusedIndex + 1).clamp(0, selectedItems.length - 1);
      if (nextIndex != _focusedIndex) {
        setState(() => _focusedIndex = nextIndex);
        _scrollFocusedChipIntoView(selectedItems);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      final int prevIndex =
      (_focusedIndex - 1).clamp(0, selectedItems.length - 1);
      if (prevIndex != _focusedIndex) {
        setState(() => _focusedIndex = prevIndex);
        _scrollFocusedChipIntoView(selectedItems);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.home) {
      if (_focusedIndex != 0) {
        setState(() => _focusedIndex = 0);
        _scrollFocusedChipIntoView(selectedItems);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.end) {
      final int lastIndex = selectedItems.length - 1;
      if (_focusedIndex != lastIndex) {
        setState(() => _focusedIndex = lastIndex);
        _scrollFocusedChipIntoView(selectedItems);
      }
      return KeyEventResult.handled;
    }

    // 2. Remove focused chip: Delete / Backspace / Mnemonic + X (Alt+X on Win, Ctrl+X on macOS)
    final bool isDeleteKey =
        key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace;
    final bool isMnemonicX = key == LogicalKeyboardKey.keyX &&
        MnemonicModifier.mnemonic.isPressed(keyboard);

    if (isDeleteKey || isMnemonicX) {
      final int safeIndex = _focusedIndex.clamp(0, selectedItems.length - 1);
      _removeAtIndex(selectedItems, safeIndex);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget buildContent(BuildContext context) {
    final List<ITEM> selectedItems =
    widget.lovModel.selectedItems.cast<ITEM>().toList();

    if (selectedItems.isEmpty && widget.config.hideWhenEmpty) {
      return const SizedBox.shrink();
    }

    // Prune stale chip keys and clamp _focusedIndex safely.
    final Set<Comparable> activeIds = selectedItems.map((e) => e.id).toSet();
    _chipKeys.removeWhere((id, _) => !activeIds.contains(id));
    if (selectedItems.isEmpty) {
      _focusedIndex = 0;
    } else if (_focusedIndex >= selectedItems.length) {
      _focusedIndex = selectedItems.length - 1;
    }

    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;
    final Decoration effectiveDecoration = widget.style.decoration ??
        BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        );

    return Container(
      height: widget.style.height,
      padding: widget.style.padding,
      decoration: effectiveDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (widget.config.showCountLabel) ...[
            Text(
              'Selected (${selectedItems.length})',
              style: Theme
                  .of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: selectedItems.isEmpty
                ? Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.style.emptyText,
                style: Theme
                    .of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(
                  color: colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.7),
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
                : _buildHorizontalChipList(context, selectedItems),
          ),
          if (widget.config.showClearAllButton && selectedItems.isNotEmpty) ...[
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.clear_all, size: 18),
              tooltip: widget.style.clearAllTooltip,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: () => widget.lovModel.clearSelection(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHorizontalChipList(BuildContext context,
      List<ITEM> selectedItems,) {
    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;

    // Translate vertical mouse-wheel scrolling into horizontal scrolling on Desktop/Web.
    return Listener(
      onPointerSignal: (PointerSignalEvent event) {
        if (event is PointerScrollEvent && _scrollController.hasClients) {
          final double delta = event.scrollDelta.dy != 0
              ? event.scrollDelta.dy
              : event.scrollDelta.dx;
          final double targetOffset = (_scrollController.offset + delta).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          );
          _scrollController.jumpTo(targetOffset);
        }
      },
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        itemCount: selectedItems.length,
        separatorBuilder: (_, __) => SizedBox(width: widget.style.chipSpacing),
        itemBuilder: (BuildContext context, int index) {
          final ITEM item = selectedItems[index];
          final bool isFocusedChip = index == _focusedIndex;

          return GestureDetector(
            key: _keyForItem(item),
            onTap: () {
              if (_focusedIndex != index) {
                setState(() => _focusedIndex = index);
              }
            },
            child: InputChip(
              label: Text(
                _formatItem(item),
                style: Theme
                    .of(context)
                    .textTheme
                    .bodySmall,
              ),
              selected: isFocusedChip,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              side: BorderSide(
                color: isFocusedChip
                    ? colorScheme.primary
                    : colorScheme.outlineVariant,
                width: isFocusedChip ? 1.4 : 0.8,
              ),
              onDeleted: () => _removeAtIndex(selectedItems, index),
            ),
          );
        },
      ),
    );
  }

  @override
  String getDebugLabel() => "LovSelectedItemsBar(${widget.lovModel.name})";

  @override
  bool hasError() => widget.lovModel.hasError;

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context,) =>
      [];

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.lovModel.shelf);
  }

  @override
  void executeAfterBuild() {}

  @override
  void setBuildingState({required bool isBuilding}) {}
}
