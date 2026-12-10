part of '../../../core.dart';

class FilterPanelConfig extends ViewConfig {
  final BlockViewContext? blockViewContext;
  final ScalarViewContext? scalarViewContext;
  final FilterScreenNavigationContext? screenNavigationContext;
  final bool circularFocusTraversal;

  @override
  bool get enableRegionFocus => true;

  @override
  bool get allowDescendantFocus => true;

  const FilterPanelConfig({
    super.quickSuggestionMode = QuickSuggestionMode.showIfError,
    this.blockViewContext,
    this.scalarViewContext,
    this.screenNavigationContext,
    this.circularFocusTraversal = true,
    super.focusIndicatorConfig,
  }) : super(
          enableKeyboardNavigation: false,
          mouseFocusPolicy: ViewMouseFocusPolicy.strictNavigationOnly,
        );
}
