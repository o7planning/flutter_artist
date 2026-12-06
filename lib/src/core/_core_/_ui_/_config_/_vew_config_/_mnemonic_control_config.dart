part of '../../../core.dart';

/// Configuration for [MnemonicControl] and [MnemonicControlBuilder].
class MnemonicControlConfig extends ViewConfig {
  /// Optional custom [FaMnemonicRegistry] override. Defaults to
  /// [FlutterArtist.mnemonicRegistry] when `null`.
  final FaMnemonicRegistry? registry;

  /// Optional explicit label shown in the conflict resolution dialog and used
  /// as the fallback base text when [autoTooltip] is enabled.
  final String? actionLabel;

  /// Whether to exclude the wrapped control from keyboard tab traversal.
  final bool excludeFocus;

  /// When `true` and [MnemonicControl.tooltip] is not explicitly provided,
  /// automatically wraps the child in a [Tooltip] displaying the inferred
  /// action label suffixed with the platform shortcut (e.g. `Query User (⌘ + Shift + A)`).
  ///
  /// Automatically suppressed if the child subtree already contains a [Tooltip]
  /// widget so duplicate overlapping tooltips are never rendered.
  final bool autoTooltip;

  const MnemonicControlConfig({
    this.registry,
    this.excludeFocus = true,
    this.actionLabel,
    this.autoTooltip = false,
  }) : super(
          mouseFocusPolicy: ViewMouseFocusPolicy.strictNavigationOnly,
          enableKeyboardNavigation: false,
          quickSuggestionMode: QuickSuggestionMode.none,
          focusIndicatorConfig: null,
        );
}
