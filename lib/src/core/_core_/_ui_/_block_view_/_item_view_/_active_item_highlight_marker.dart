part of '../../../core.dart';

/// Prevents double-painting indicator dots if `buildFindableItemContent` is
/// nested for the exact same item ID, while allowing sibling cells on the same
/// table row to render independently.
class _ActiveItemHighlightMarker extends InheritedWidget {
  final Comparable itemId;

  const _ActiveItemHighlightMarker({
    required this.itemId,
    required super.child,
  });

  static bool isHighlightedAbove(BuildContext context, Comparable itemId) {
    final _ActiveItemHighlightMarker? marker =
        context.getInheritedWidgetOfExactType<_ActiveItemHighlightMarker>();
    return marker != null && marker.itemId == itemId;
  }

  @override
  bool updateShouldNotify(covariant _ActiveItemHighlightMarker oldWidget) {
    return itemId != oldWidget.itemId;
  }
}
