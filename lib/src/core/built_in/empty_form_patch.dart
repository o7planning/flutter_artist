part of '__built_in_model.dart';

/// No-op [FormPatch] carrying no patch entries.
/// Retained during Phase 1 for compatibility with `FORM_PATCH` generic bounds.
class EmptyFormPatch extends FormPatch {
  EmptyFormPatch({super.source});
}
