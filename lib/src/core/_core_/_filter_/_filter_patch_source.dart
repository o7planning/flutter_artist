part of '../core.dart';

/// Identifies the business origin or workflow context of a [FilterPatch]
/// (e.g., default initial filter, deep link, quick preset, or cross-module navigation).
class FilterPatchSource extends Equatable {
  final String name;
  final String? description;

  const FilterPatchSource(
    this.name, {
    this.description,
  });

  /// Default source when no specific business origin is attached to the patch.
  static const FilterPatchSource unspecified = FilterPatchSource('unspecified');

  @override
  List<Object?> get props => [name];

  @override
  String toString() => 'FilterPatchSource($name)';
}
