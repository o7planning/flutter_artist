part of '__built_in_model.dart';

/// Built-in [FilterPatch] carrying a single string value criterion.
class StringValueFilterPatch extends FilterPatch {
  final String? stringValue;

  StringValueFilterPatch({
    required this.stringValue,
    String patchTildeCriterionName = "value~",
  }) {
    setTildeCriterionValue<String>(patchTildeCriterionName, stringValue);
  }

  @override
  String toString() {
    return "StringValueFilterPatch('$stringValue')";
  }
}
