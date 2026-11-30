part of '../../../core.dart';

/// Configuration for [MnemonicControl] and [MnemonicControlBuilder].
class MnemonicControlConfig extends ViewConfig {
  final FaMnemonicRegistry? registry;
  final bool excludeFocus;
  final String? actionLabel;

  const MnemonicControlConfig({
    this.registry,
    this.excludeFocus = true,
    this.actionLabel,
  }) : super(
          mouseFocusPolicy: ViewMouseFocusPolicy.strictNavigationOnly,
          enableKeyboardNavigation: false,
          quickSuggestionMode: QuickSuggestionMode.none,
          focusIndicatorConfig: null,
        );
}
