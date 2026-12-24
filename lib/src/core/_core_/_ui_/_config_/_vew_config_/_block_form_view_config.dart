part of '../../../core.dart';

class BlockFormViewConfig extends FormViewConfig {
  final BlockScreenNavigationContext? screenNavigationContext;

  @override
  final bool circularFocusTraversal;

  @override
  final bool showCreationBanner;

  const BlockFormViewConfig({
    this.screenNavigationContext,
    super.quickSuggestionMode = QuickSuggestionMode.showIfError,
    this.circularFocusTraversal = true,
    this.showCreationBanner = true,
    super.focusIndicatorConfig,
  });
}
