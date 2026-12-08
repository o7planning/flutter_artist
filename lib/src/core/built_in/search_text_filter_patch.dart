part of '__built_in_model.dart';

/// Built-in [FilterPatch] carrying a single search text criterion.
class SearchTextFilterPatch extends FilterPatch {
  final String? searchText;

  SearchTextFilterPatch({
    required this.searchText,
    String patchTildeCriterionName = "searchText~",
  }) {
    setTildeCriterionValue<String>(patchTildeCriterionName, searchText);
  }

  @override
  String toString() {
    return "SearchTextFilterPatch('$searchText')";
  }
}
