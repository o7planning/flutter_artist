part of '../../core.dart';

/// Utility class for building non-intrusive visual focus indicators and handling list navigation.
class _ViewFocusUtils {
  /// Helper to handle Up / Down / Home / End arrow keys for any [Block] items list.
  static KeyEventResult handleBlockItemsKeyEvent({
    required Block block,
    required KeyEvent event,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown) {
      return _navigateBlockItemByOffset(block, 1)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      return _navigateBlockItemByOffset(block, -1)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.home) {
      return _navigateBlockToEdgeItem(block, first: true)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.end) {
      return _navigateBlockToEdgeItem(block, first: false)
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }

    return KeyEventResult.ignored;
  }

  static bool _navigateBlockItemByOffset(Block block, int offset) {
    final List items = block.items;
    if (items.isEmpty) return false;

    if (FlutterArtist.executor.isBusy) {
      return true;
    }

    final Object? currentItem = block.currentItem;
    int currentIndex = -1;
    if (currentItem != null) {
      currentIndex = items.indexOf(currentItem);
    }

    final int targetIndex;
    if (currentIndex == -1) {
      targetIndex = offset > 0 ? 0 : items.length - 1;
    } else {
      targetIndex = (currentIndex + offset).clamp(0, items.length - 1);
    }

    if (targetIndex == currentIndex) {
      // return true;
    }

    block.refreshItemAndSetAsCurrent(item: items[targetIndex]);
    return true;
  }

  static bool _navigateBlockToEdgeItem(Block block, {required bool first}) {
    final List items = block.items;
    if (items.isEmpty) return false;

    if (FlutterArtist.executor.isBusy) {
      return true;
    }

    final dynamic targetItem = first ? items.first : items.last;
    if (block.isCurrentItem(targetItem)) {
      return true;
    }

    block.refreshItemAndSetAsCurrent(item: targetItem);
    return true;
  }

  /// Handles keyboard navigation and selection inside a [LovView]:
  /// - `ArrowDown` / `ArrowUp` / `Home` / `End`: moves [LovModel.highlightedItem].
  /// - `Space`: toggles selection of [LovModel.highlightedItem].
  /// - `Enter`: selects [LovModel.highlightedItem] in single-selection mode and
  ///   invokes [onConfirm] (if provided) to confirm the dialog.
  static KeyEventResult handleLovItemsKeyEvent({
    required LovModel lovModel,
    required KeyEvent event,
    VoidCallback? onConfirm,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }

    if (FlutterArtist.executor.isBusy) {
      return KeyEventResult.handled;
    }

    final LogicalKeyboardKey key = event.logicalKey;

    // 1. Highlight cursor navigation (supports KeyRepeatEvent for fast scrolling).
    if (key == LogicalKeyboardKey.arrowDown) {
      return lovModel.highlightNextItem()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      return lovModel.highlightPreviousItem()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.home) {
      return lovModel.highlightFirstItem()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    } else if (key == LogicalKeyboardKey.end) {
      return lovModel.highlightLastItem()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }

    // 2. Selection & confirmation actions (KeyDownEvent only to prevent key-repeat flicker).
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.space) {
      final dynamic highlighted = lovModel.highlightedItem;
      if (highlighted == null) {
        return KeyEventResult.ignored;
      }
      lovModel.toggleSelectItem(highlighted);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (lovModel.selectionMode == LovSelectionMode.single) {
        final dynamic highlighted = lovModel.highlightedItem;
        if (highlighted != null) {
          lovModel.setSelectedItem(highlighted, selected: true);
        }
      }
      if (onConfirm != null) {
        onConfirm();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    return KeyEventResult.ignored;
  }
}
