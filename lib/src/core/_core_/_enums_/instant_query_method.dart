part of '_enums.dart';

/// Specifies which query method [FilterModel] automatically invokes when
/// [FilterApplyPolicy.instant] is active.
enum InstantQueryMethod {
  /// Invokes `filterModel.query()`, refreshing only bound [Block]s and
  /// [Scalar]s that are currently visible on the UI.
  query,

  /// Invokes `filterModel.queryAll()`, refreshing all bound [Block]s and
  /// [Scalar]s regardless of UI visibility.
  queryAll,
}
