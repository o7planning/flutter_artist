part of '../core.dart';

class FilterModelConfig {
  /// Defines the application policy governing how filter criteria transitions
  /// are committed from draft state to applied state.
  ///
  /// Defaults to [FilterApplyPolicy.explicit].
  final FilterApplyPolicy applyPolicy;

  /// Defines the query method triggered automatically on filter changes when
  /// [applyPolicy] is [FilterApplyPolicy.instant].
  ///
  /// Defaults to [InstantQueryMethod.query].
  final InstantQueryMethod instantQueryMethod;

  const FilterModelConfig({
    this.applyPolicy = FilterApplyPolicy.explicit,
    this.instantQueryMethod = InstantQueryMethod.query,
  });

  FilterModelConfig copy() {
    return FilterModelConfig(
      applyPolicy: applyPolicy,
      instantQueryMethod: instantQueryMethod,
    );
  }
}
