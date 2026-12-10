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

  /// Resolves the ancestor [ScrollableState] matching [primaryScrollAxis],
  /// skipping orthogonal inner scrollers (such as horizontal table column
  /// scrollers) so horizontal scroll offsets remain undisturbed.
  ScrollableState? _findAxisScrollable(BuildContext context) {
    ScrollableState? fallback;
    ScrollableState? current = Scrollable.maybeOf(context);
    while (current != null) {
      fallback ??= current;
      if (axisDirectionToAxis(current.axisDirection) == primaryScrollAxis) {
        return current;
      }
      current = Scrollable.maybeOf(current.context);
    }
    return fallback;
  }

  Future<void> _ensureVisibleOnPrimaryAxis({
    required BuildContext mountedContext,
    required double alignment,
    required Duration duration,
    required Curve curve,
  }) async {
    final RenderObject? renderObject = mountedContext.findRenderObject();
    final ScrollableState? scrollable = _findAxisScrollable(mountedContext);
    if (renderObject == null || scrollable == null) {
      return;
    }
    await scrollable.position.ensureVisible(
      renderObject,
      alignment: alignment,
      duration: duration,
      curve: curve,
    );
  }

  /// Scrolls the primary [ScrollPosition] so [targetItem] becomes visible,
  /// using monotonic bracket search with bisection guard when [targetItem]
  /// is virtualized and not yet mounted.
  Future<bool> revealItem({
    required ITEM targetItem,
    required List<ITEM> allItems,
    double alignment = 0.3,
    Duration duration = const Duration(milliseconds: 160),
    Curve curve = Curves.easeOutCubic,
  }) async {
    final int targetIndex = allItems.indexWhere(
      (ITEM e) => e.id == targetItem.id,
    );
    if (targetIndex < 0) {
      return false;
    }

    // 1. Fast path: at least one widget or cell for targetItem is mounted.
    final BuildContext? directContext = findBuildContext(targetItem);
    if (directContext != null) {
      await _ensureVisibleOnPrimaryAxis(
        mountedContext: directContext,
        alignment: alignment,
        duration: duration,
        curve: curve,
      );
      return true;
    }

    // 2. Virtualized path: locate the primary-axis ScrollPosition from any
    // currently visible item and converge using monotonic bracket search.
    final BuildContext? sampleContext = _anyMountedContext;
    if (sampleContext == null) {
      return false;
    }
    final ScrollableState? scrollable = _findAxisScrollable(sampleContext);
    if (scrollable == null) {
      return false;
    }
    final ScrollPosition position = scrollable.position;
    if (!position.hasPixels || !position.hasContentDimensions) {
      return false;
    }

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

      // Bisection guard for layouts with high item-height variance
      // (such as WaterfallFlow).
      final double edgeMargin = bracketSpan * 0.15;
      if ((nextOffset - lowOffset) < edgeMargin ||
          (highOffset - nextOffset) < edgeMargin) {
        nextOffset = (lowOffset + highOffset) / 2.0;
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
          alignment: alignment,
          duration: duration,
          curve: curve,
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
        alignment: alignment,
        duration: duration,
        curve: curve,
      );
      return true;
    }
    return false;
  }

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
