part of '_enums.dart';

/// Declares the minimum [BlockViewContext] floor assumed by a [Block] query
/// operation when combined with the highest context currently demanded by
/// visible UI views on screen.
enum BlockViewContextAvailability {
  /// Assumes at least item-list context is available; higher contexts
  /// (`itemDetail`, `form`) still win if present on visible views.
  assumeItemsContextAvailable,

  /// Assumes at least item-detail context is available (selects a current item
  /// and loads `ITEM_DETAIL` when needed).
  assumeItemDetailContextAvailable,

  /// Assumes form context is available (selects a current item, loads
  /// `ITEM_DETAIL`, and synchronizes `BlockFormModel` if configured).
  assumeFormContextAvailable;

  /// Maps this availability floor to its corresponding [BlockViewContext].
  BlockViewContext toBlockViewContext() => switch (this) {
        assumeItemsContextAvailable => BlockViewContext.items,
        assumeItemDetailContextAvailable => BlockViewContext.itemDetail,
        assumeFormContextAvailable => BlockViewContext.form,
      };

  bool get provideItemsContext => toBlockViewContext().provideItemsContext;

  bool get provideItemDetailContext =>
      toBlockViewContext().provideItemDetailContext;

  bool get provideFormContext => toBlockViewContext().provideFormContext;

  /// Returns the higher of [uiContext] and this availability floor.
  BlockViewContext effectiveContext(BlockViewContext? uiContext) {
    final BlockViewContext floor = toBlockViewContext();
    if (uiContext == null) return floor;
    return uiContext.index >= floor.index ? uiContext : floor;
  }
}
