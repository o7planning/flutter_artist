part of '../../../core.dart';

/// Tracks mounted [BuildContext] instances for visible items—supporting both
/// 1-to-1 card/row layouts and 1-to-many cell anchors per row (e.g. Davi)—and
/// reveals any target item along [primaryScrollAxis] without altering
/// `block.currentItem`.
class _ItemViewRegistry<ITEM extends Identifiable<Comparable>> {
  final Axis primaryScrollAxis;
  final Map<Comparable, _MountedItemGroup<ITEM>> _entries = {};

  _ItemViewRegistry({
    this.primaryScrollAxis = Axis.vertical,
  });

  void register(ITEM item, BuildContext context) {
    final Comparable key = item.id;
    final _MountedItemGroup<ITEM> group = _entries.putIfAbsent(
      key,
      () => _MountedItemGroup<ITEM>(item: item),
    );
    group.item = item;
    group.contexts.add(context);
  }

  void unregister(ITEM item, BuildContext context) {
    final Comparable key = item.id;
    final _MountedItemGroup<ITEM>? group = _entries[key];
    if (group == null) {
      return;
    }
    group.contexts.remove(context);
    if (group.contexts.isEmpty) {
      _entries.remove(key);
    }
  }

  /// Returns the primary mounted [BuildContext] for [item] (typically the
  /// first/leftmost mounted cell), pruning any unmounted contexts lazily.
  BuildContext? findBuildContext(ITEM item) {
    final Comparable key = item.id;
    final _MountedItemGroup<ITEM>? group = _entries[key];
    if (group == null) {
      return null;
    }
    group.contexts.removeWhere((BuildContext ctx) => !ctx.mounted);
    if (group.contexts.isEmpty) {
      _entries.remove(key);
      return null;
    }
    return group.contexts.first;
  }

  BuildContext? get _anyMountedContext {
    for (final _MountedItemGroup<ITEM> group in _entries.values) {
      for (final BuildContext ctx in group.contexts) {
        if (ctx.mounted) {
          return ctx;
        }
      }
    }
    return null;
  }

  /// Resolves the primary-axis [ScrollableState] by first checking ancestors of
  /// [itemContext] (standard 1D scrollables), and falling back to descendant
  /// search under [rootContext] (for 2D table widgets like Davi where the
  /// vertical Scrollable is a sibling of the cell viewport).
  ScrollableState? _findAxisScrollable({
    required BuildContext itemContext,
    BuildContext? rootContext,
  }) {
    // 1. Ancestor search (ListView, GridView, WaterfallFlow, SingleChildScrollView).
    ScrollableState? current = Scrollable.maybeOf(itemContext);
    while (current != null) {
      if (axisDirectionToAxis(current.axisDirection) == primaryScrollAxis &&
          current.position.hasContentDimensions &&
          current.position.maxScrollExtent > current.position.minScrollExtent) {
        return current;
      }
      current = Scrollable.maybeOf(current.context);
    }

    // 2. Descendant search from BlockItemsView root (Davi / TwoDimensionalScrollable).
    if (rootContext != null && rootContext.mounted) {
      ScrollableState? bestMatch;
      void visit(Element element) {
        if (bestMatch != null) return;
        if (element is StatefulElement) {
          final State state = element.state;
          if (state is ScrollableState &&
              axisDirectionToAxis(state.axisDirection) == primaryScrollAxis &&
              state.position.hasContentDimensions &&
              state.position.maxScrollExtent > state.position.minScrollExtent) {
            bestMatch = state;
            return;
          }
        }
        element.visitChildren(visit);
      }

      rootContext.visitChildElements(visit);
      if (bestMatch != null) {
        return bestMatch;
      }
    }

    return Scrollable.maybeOf(itemContext);
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> _ensureVisibleOnPrimaryAxis({
    required BuildContext mountedContext,
    BuildContext? rootContext,
    required double alignment,
    required Duration duration,
    required Curve curve,
    bool onlyIfNotVisible = false,
    bool isFirstItem = false,
    bool isLastItem = false,
  }) async {
    final RenderObject? renderObject = mountedContext.findRenderObject();
    final ScrollableState? scrollable = _findAxisScrollable(
      itemContext: mountedContext,
      rootContext: rootContext,
    );
    if (renderObject == null || scrollable == null) {
      return;
    }

    final ScrollPosition position = scrollable.position;
    if (!position.hasPixels || !position.hasContentDimensions) {
      return;
    }

    // Standard 1D RenderAbstractViewport path (returns null safely for 2D
    // viewports such as Davi).
    final RenderAbstractViewport? abstractViewport =
    RenderAbstractViewport.maybeOf(renderObject);
    if (abstractViewport != null) {
      if (onlyIfNotVisible) {
        final double topOffset =
            abstractViewport.getOffsetToReveal(renderObject, 0.0).offset;
        final double bottomOffset =
            abstractViewport.getOffsetToReveal(renderObject, 1.0).offset;
        if (topOffset >= bottomOffset &&
            position.pixels >= bottomOffset &&
            position.pixels <= topOffset) {
          return;
        }
      }

      await position.ensureVisible(
        renderObject,
        alignment: alignment,
        duration: duration,
        curve: curve,
      );
      return;
    }

    // Sibling-scrollable / 2D viewport path (e.g. Davi): compute cell offset
    // directly against the Scrollable's RenderBox.
    final RenderObject? viewportObject = scrollable.context.findRenderObject();
    if (renderObject is RenderBox &&
        viewportObject is RenderBox &&
        renderObject.hasSize &&
        viewportObject.hasSize) {
      final double itemExtent = primaryScrollAxis == Axis.vertical
          ? renderObject.size.height
          : renderObject.size.width;

      // In 2D tables (e.g. Davi), pinned headers or bottom scrollbars share
      // the outer Scrollable's RenderBox. Snap cleanly to the scroll bounds
      // when targeting the very first or very last item.
      if (isFirstItem &&
          (position.pixels - position.minScrollExtent).abs() >= 1.0 &&
          (position.pixels - position.minScrollExtent) <= itemExtent * 2.0) {
        await position.animateTo(
          position.minScrollExtent,
          duration: duration,
          curve: curve,
        );
        return;
      }
      if (isLastItem &&
          (position.maxScrollExtent - position.pixels).abs() >= 1.0 &&
          (position.maxScrollExtent - position.pixels) <= itemExtent * 2.0) {
        await position.animateTo(
          position.maxScrollExtent,
          duration: duration,
          curve: curve,
        );
        return;
      }

      final Offset topLeft = renderObject.localToGlobal(
        Offset.zero,
        ancestor: viewportObject,
      );
      final double itemStart =
      primaryScrollAxis == Axis.vertical ? topLeft.dy : topLeft.dx;
      final double viewportExtent = primaryScrollAxis == Axis.vertical
          ? viewportObject.size.height
          : viewportObject.size.width;

      if (itemStart >= 0 && (itemStart + itemExtent) <= viewportExtent) {
        return;
      }

      final double desiredStart =
          (viewportExtent - itemExtent) * alignment.clamp(0.0, 1.0);
      final double delta = itemStart - desiredStart;
      final double targetOffset = (position.pixels + delta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );

      if ((targetOffset - position.pixels).abs() >= 1.0) {
        await position.animateTo(
          targetOffset,
          duration: duration,
          curve: curve,
        );
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Scrolls the primary [ScrollPosition] so [targetItem] becomes visible,
  /// using direct boundary snaps for end items and monotonic bracket search
  /// with bisection fallback when [targetItem] is virtualized.
  Future<bool> revealItem({
    required ITEM targetItem,
    required List<ITEM> allItems,
    BuildContext? rootContext,
    double alignment = 0.3,
    Duration duration = const Duration(milliseconds: 160),
    Curve curve = Curves.easeOutCubic,
    bool onlyIfNotVisible = false,
  }) async {
    final int targetIndex = allItems.indexWhere(
      (ITEM e) => e.id == targetItem.id,
    );
    if (targetIndex < 0) {
      return false;
    }

    final bool isFirstItem = targetIndex == 0;
    final bool isLastItem = targetIndex == allItems.length - 1;

    // 1. Fast path: at least one widget or cell for targetItem is mounted.
    final BuildContext? directContext = findBuildContext(targetItem);
    if (directContext != null) {
      await _ensureVisibleOnPrimaryAxis(
        mountedContext: directContext,
        rootContext: rootContext,
        alignment: alignment,
        duration: duration,
        curve: curve,
        onlyIfNotVisible: onlyIfNotVisible,
        isFirstItem: isFirstItem,
        isLastItem: isLastItem,
      );
      return true;
    }

    // 2. Virtualized path: locate the primary-axis ScrollPosition.
    final BuildContext? sampleContext = _anyMountedContext;
    if (sampleContext == null) {
      return false;
    }
    final ScrollableState? scrollable = _findAxisScrollable(
      itemContext: sampleContext,
      rootContext: rootContext,
    );
    if (scrollable == null) {
      return false;
    }
    final ScrollPosition position = scrollable.position;
    if (!position.hasPixels || !position.hasContentDimensions) {
      return false;
    }

    // 2a. Direct boundary snap for the very first or last item in 1 frame.
    if (isFirstItem || isLastItem) {
      final double boundaryOffset =
          isFirstItem ? position.minScrollExtent : position.maxScrollExtent;
      if ((boundaryOffset - position.pixels).abs() >= 1.0) {
        position.jumpTo(boundaryOffset);
        await WidgetsBinding.instance.endOfFrame;
      }
      final BuildContext? boundaryContext = findBuildContext(targetItem);
      if (boundaryContext != null) {
        await _ensureVisibleOnPrimaryAxis(
          mountedContext: boundaryContext,
          rootContext: rootContext,
          alignment: alignment,
          duration: duration,
          curve: curve,
          onlyIfNotVisible: onlyIfNotVisible,
          isFirstItem: isFirstItem,
          isLastItem: isLastItem,
        );
        return true;
      }
    }

    // 2b. Monotonic bracket search for interior items.
    final Map<Comparable, int> indexById = <Comparable, int>{
      for (int i = 0; i < allItems.length; i++) allItems[i].id: i,
    };

    double lowOffset = position.minScrollExtent;
    double highOffset = position.maxScrollExtent;
    int lowIndex = 0;
    int highIndex = math.max(0, allItems.length - 1);

    final (int? curMin, int? curMax) = _mountedIndexBounds(indexById);
    if (curMin != null && curMax != null) {
      if (targetIndex < curMin) {
        highOffset = position.pixels;
        highIndex = curMin;
      } else if (targetIndex > curMax) {
        lowOffset = position.pixels;
        lowIndex = curMax;
      }
    }

    const int maxSteps = 8;
    for (int step = 0; step < maxSteps; step++) {
      if ((highOffset - lowOffset).abs() < 1.0 || highIndex <= lowIndex) {
        break;
      }

      final double bracketSpan = highOffset - lowOffset;
      final double ratio =
          ((targetIndex - lowIndex) / (highIndex - lowIndex)).clamp(0.0, 1.0);
      double nextOffset = lowOffset + ratio * bracketSpan;

      // Apply bisection guard from step 1 onward so step 0 can jump directly
      // near boundaries while skewed-height layouts (e.g., WaterfallFlow)
      // still converge in O(log N) steps.
      if (step >= 1) {
        final double edgeMargin = bracketSpan * 0.15;
        if ((nextOffset - lowOffset) < edgeMargin ||
            (highOffset - nextOffset) < edgeMargin) {
          nextOffset = (lowOffset + highOffset) / 2.0;
        }
      }

      nextOffset = nextOffset.clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((nextOffset - position.pixels).abs() < 1.0) {
        break;
      }

      position.jumpTo(nextOffset);
      await WidgetsBinding.instance.endOfFrame;

      final BuildContext? mountedContext = findBuildContext(targetItem);
      if (mountedContext != null) {
        await _ensureVisibleOnPrimaryAxis(
          mountedContext: mountedContext,
          rootContext: rootContext,
          alignment: alignment,
          duration: duration,
          curve: curve,
          onlyIfNotVisible: onlyIfNotVisible,
          isFirstItem: isFirstItem,
          isLastItem: isLastItem,
        );
        return true;
      }

      final (int? minIdx, int? maxIdx) = _mountedIndexBounds(indexById);
      if (minIdx == null || maxIdx == null) {
        break;
      }

      if (targetIndex < minIdx) {
        highOffset = position.pixels;
        highIndex = minIdx;
      } else if (targetIndex > maxIdx) {
        lowOffset = position.pixels;
        lowIndex = maxIdx;
      } else {
        break;
      }
    }

    final BuildContext? finalContext = findBuildContext(targetItem);
    if (finalContext != null) {
      await _ensureVisibleOnPrimaryAxis(
        mountedContext: finalContext,
        rootContext: rootContext,
        alignment: alignment,
        duration: duration,
        curve: curve,
        onlyIfNotVisible: onlyIfNotVisible,
        isFirstItem: isFirstItem,
        isLastItem: isLastItem,
      );
      return true;
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  (int?, int?) _mountedIndexBounds(Map<Comparable, int> indexById) {
    int? minIdx;
    int? maxIdx;
    for (final _MountedItemGroup<ITEM> group in _entries.values) {
      final bool hasMounted = group.contexts.any((BuildContext c) => c.mounted);
      if (!hasMounted) {
        continue;
      }
      final int? idx = indexById[group.item.id];
      if (idx == null) {
        continue;
      }
      minIdx = minIdx == null ? idx : math.min(minIdx, idx);
      maxIdx = maxIdx == null ? idx : math.max(maxIdx, idx);
    }
    return (minIdx, maxIdx);
  }
}
