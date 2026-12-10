part of '_enums.dart';

/// String matching strategy used by client-side Type-Ahead search.
enum TypeAheadMatchMode {
  /// Splits the query by whitespace and matches when every non-empty token
  /// appears anywhere in the item's searchable text, regardless of order.
  allWords,

  /// Matches when the item's searchable text contains the contiguous query.
  containsIgnoreCase,

  /// Matches when the item's searchable text starts with the query.
  startsWithIgnoreCase,

  /// Fuzzy subsequence match: every character of the query appears in order
  /// from left to right (not necessarily adjacent).
  subsequence,
}
