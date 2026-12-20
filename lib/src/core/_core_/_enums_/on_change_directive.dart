part of '_enums.dart';

/// Policy returned by [FilterModel.onPlainTildeCriterionChanged] and
/// [FilterModel.onOptTildeCriterionChanged] after Stage 1 updates the draft workspace.
enum OnChangeDirective {
  /// Proceeds with the default action defined by `FilterModelConfig.applyPolicy`
  /// (commits draft and auto-queries in `instant` mode; keeps draft in `explicit` mode).
  continueDefault,

  /// Skips the default commit/auto-query step for this change cycle.
  stopDefault,
}
