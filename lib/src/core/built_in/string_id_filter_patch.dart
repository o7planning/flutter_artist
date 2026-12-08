part of '__built_in_model.dart';

/// Built-in [FilterPatch] carrying a single string ID criterion.
class StringIdFilterPatch extends FilterPatch {
  final String? idValue;

  StringIdFilterPatch({
    required this.idValue,
    String patchTildeCriterionName = "id~",
  }) {
    setTildeCriterionValue<String>(patchTildeCriterionName, idValue);
  }

  @override
  String toString() {
    return "StringIdFilterPatch('$idValue')";
  }
}
