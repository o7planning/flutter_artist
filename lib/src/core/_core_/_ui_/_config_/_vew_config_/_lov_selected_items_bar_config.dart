part of '../../../core.dart';

/// Configuration for [LovSelectedItemsBar], enabling keyboard region focus
/// and horizontal chip navigation via arrow keys.
class LovSelectedItemsBarConfig extends ViewConfig {
  /// Whether to hide the bar completely when no items are selected.
  final bool hideWhenEmpty;

  /// Whether to show the leading count badge (e.g., `"Selected (3)"`).
  final bool showCountLabel;

  /// Whether to show the trailing clear-all action button.
  final bool showClearAllButton;

  const LovSelectedItemsBarConfig({
    super.enableKeyboardNavigation = true,
    super.mouseFocusPolicy = ViewMouseFocusPolicy.clickToFocus,
    super.quickSuggestionMode = QuickSuggestionMode.none,
    super.focusIndicatorConfig,
    this.hideWhenEmpty = false,
    this.showCountLabel = true,
    this.showClearAllButton = true,
  });
}
