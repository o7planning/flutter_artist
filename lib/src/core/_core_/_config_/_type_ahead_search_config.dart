part of '../core.dart';

/// Optional custom text normalizer signature for client-side Type-Ahead search.
typedef TypeAheadTextNormalizer = String Function(String input);

/// Configuration for client-side Type-Ahead (find-as-you-type) search and
/// unified preview cursor navigation inside [BlockItemsView] and
/// [BlockItemsViewBuilder].
class TypeAheadSearchConfig {
  /// Whether client-side Type-Ahead character capture is enabled.
  final bool enabled;

  /// Screen corner where the floating search query badge is displayed.
  final TypeAheadBadgeAlignment badgeAlignment;

  /// Matching strategy applied against `Block.getItemSearchText(item)`.
  /// Defaults to [TypeAheadMatchMode.allWords].
  final TypeAheadMatchMode matchMode;

  /// Whether diacritics and accents (e.g., Vietnamese, German, French) are
  /// folded during comparison via `removeDiacritics`.
  final bool accentInsensitive;

  /// Optional custom normalizer overriding the default case/diacritic folding.
  final TypeAheadTextNormalizer? customNormalizer;

  /// Optional inactivity timeout after which the next keystroke starts a fresh
  /// search query instead of appending to the previous query.
  final Duration? autoResetDuration;

  /// Whether the active Type-Ahead query is cleared when the view loses focus.
  final bool resetOnFocusLost;

  /// Whether `Ctrl+V` / `Cmd+V` pastes clipboard text into the Type-Ahead query.
  final bool enablePaste;

  /// Custom fill color for the top-right indicator dot shown on the active
  /// preview/matched item. Defaults to [ColorScheme.primary].
  final Color? matchDotColor;

  /// Diameter in logical pixels of the top-right indicator dot shown on the
  /// active preview/matched item.
  final double matchDotSize;

  /// Top offset in logical pixels for the indicator dot.
  final double matchDotTopOffset;

  /// Right offset in logical pixels for the indicator dot.
  final double matchDotRightOffset;

  final int matchDotPulseCount;

  const TypeAheadSearchConfig({
    this.enabled = true,
    this.badgeAlignment = TypeAheadBadgeAlignment.topLeft,
    this.matchMode = TypeAheadMatchMode.allWords,
    this.accentInsensitive = true,
    this.customNormalizer,
    this.autoResetDuration,
    this.resetOnFocusLost = true,
    this.enablePaste = true,
    this.matchDotColor,
    this.matchDotSize = 8.0,
    this.matchDotTopOffset = 5.0,
    this.matchDotRightOffset = 5.0,
    int matchDotPulseCount = 2,
  }) : matchDotPulseCount = matchDotPulseCount < 1 ? 1 : matchDotPulseCount;
}
