part of '../../../core.dart';

abstract class FormViewConfig extends ViewConfig {
  bool get circularFocusTraversal => false;

  /// Whether to show a compact mode banner above the form while in creation
  /// mode (e.g., "New Item" or "Duplicated Draft · Unsaved").
  bool get showCreationBanner => true;

  @override
  bool get enableRegionFocus => true;

  @override
  bool get allowDescendantFocus => true;

  const FormViewConfig({
    required super.quickSuggestionMode,
    super.focusIndicatorConfig,
  }) : super(
          enableKeyboardNavigation: false,
          mouseFocusPolicy: ViewMouseFocusPolicy.strictNavigationOnly,
        );
}

class InternalFormViewConfig extends FormViewConfig {
  const InternalFormViewConfig({
    super.quickSuggestionMode = QuickSuggestionMode.none,
  });
}
