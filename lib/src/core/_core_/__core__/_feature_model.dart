part of '../core.dart';

/// Base contract for all stateful models managed within a [FeatureModule]
/// ([Shelf] or [Activity]).
///
/// Implemented by both top-level [PrimaryFeatureModel]s and subordinate models
/// such as [FormModel], [FilterModel], [PaginationModel], and [StageModel].
abstract interface class FeatureModel {
  /// The owning [FeatureModule] ([Shelf] or [Activity]) that hosts this model.
  FeatureModule get module;

  /// The owning [PrimaryFeatureModel] ([Block], [Scalar], [Prozess], or [Task])
  /// that coordinates this model, or `null` if this model is attached directly
  /// to the [module].
  PrimaryFeatureModel? get primaryModel;
}

/// High-level, user-facing model that serves as a primary functional unit
/// inside a [FeatureModule] ([Block], [Scalar], [Prozess], or [Task]).
///
/// A [PrimaryFeatureModel] owns and coordinates subordinate [FeatureModel]s
/// (such as forms, filters, and pagination) and acts as the primary target
/// for UI bindings, keyboard focus regions, and state inspection.
abstract interface class PrimaryFeatureModel implements FeatureModel {
  /// Unique identifier of this primary model within its owning [FeatureModule].
  String get name;

  /// Builds the dedicated state inspector widget for this primary model
  /// (e.g., [DebugBlockStateView], [DebugScalarStateView],
  /// [DebugProzessStateView], or [DebugTaskStateView]).
  Widget buildDebugStateView({
    required bool vertical,
    bool showTitle = true,
  });
}