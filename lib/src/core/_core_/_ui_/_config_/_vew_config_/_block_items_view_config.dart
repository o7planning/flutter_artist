part of '../../../core.dart';

class BlockItemsViewConfig extends ViewConfig {
  final BlockScreenNavigationContext? screenNavigationContext;

  final BlockViewContext blockViewContext;

  /// Configuration for client-side Type-Ahead search inside this view.
  final TypeAheadSearchConfig typeAheadConfig;

  const BlockItemsViewConfig({
    super.enableKeyboardNavigation = true,
    super.mouseFocusPolicy = ViewMouseFocusPolicy.strictNavigationOnly,
    this.screenNavigationContext,
    super.quickSuggestionMode = QuickSuggestionMode.showIfError,
    this.blockViewContext = BlockViewContext.items,
    super.focusIndicatorConfig,
    this.typeAheadConfig = const TypeAheadSearchConfig(),
  });
}
