part of '../../core.dart';

/// Identifies the business origin or workflow context of a [FormPatch]
/// (e.g., default toolbar creation, cloning, or creating from a related document).
///
/// Lifecycle modes such as creation vs. edit are tracked separately by [FormMode].
class FormPatchSource extends Equatable {
  final String name;
  final String? description;

  const FormPatchSource(
    this.name, {
    this.description,
  });

  /// Default source when no specific business origin is attached to the patch.
  static const FormPatchSource unspecified = FormPatchSource('unspecified');

  @override
  List<Object?> get props => [name];

  @override
  String toString() => 'FormPatchSource($name)';
}
