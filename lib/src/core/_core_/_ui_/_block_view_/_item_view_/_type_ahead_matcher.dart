part of '../../../core.dart';

/// Text normalization and multi-mode matching engine for client-side
/// Type-Ahead search (using `diacritic` for cross-language Latin folding).
class _TypeAheadMatcher {
  const _TypeAheadMatcher._();

  static final RegExp _whitespacePattern = RegExp(r'\s+');

  static String normalize(
    String input, {
    required TypeAheadSearchConfig config,
  }) {
    if (config.customNormalizer != null) {
      return config.customNormalizer!(input);
    }
    final String folded =
        config.accentInsensitive ? removeDiacritics(input) : input;
    return folded.toLowerCase();
  }

  /// Pre-splits the normalized query into non-empty whitespace-delimited tokens
  /// for [TypeAheadMatchMode.allWords].
  static List<String> tokenize(String normalizedQuery) {
    final String trimmed = normalizedQuery.trim();
    if (trimmed.isEmpty) {
      return const <String>[];
    }
    return trimmed.split(_whitespacePattern);
  }

  /// Evaluates whether [normalizedHaystack] matches [normalizedNeedle] (and its
  /// pre-split [tokens]) under [matchMode].
  static bool matches({
    required String normalizedHaystack,
    required String normalizedNeedle,
    required List<String> tokens,
    required TypeAheadMatchMode matchMode,
  }) {
    switch (matchMode) {
      case TypeAheadMatchMode.allWords:
        if (tokens.isEmpty) {
          return true;
        }
        for (final String token in tokens) {
          if (!normalizedHaystack.contains(token)) {
            return false;
          }
        }
        return true;

      case TypeAheadMatchMode.containsIgnoreCase:
        return normalizedHaystack.contains(normalizedNeedle);

      case TypeAheadMatchMode.startsWithIgnoreCase:
        return normalizedHaystack.startsWith(normalizedNeedle);

      case TypeAheadMatchMode.subsequence:
        return _isSubsequence(normalizedNeedle, normalizedHaystack);
    }
  }

  /// Linear O(n) two-pointer subsequence check.
  static bool _isSubsequence(String needle, String haystack) {
    if (needle.isEmpty) return true;
    int needleIndex = 0;
    final int needleLen = needle.length;
    for (int i = 0; i < haystack.length && needleIndex < needleLen; i++) {
      if (haystack.codeUnitAt(i) == needle.codeUnitAt(needleIndex)) {
        needleIndex++;
      }
    }
    return needleIndex == needleLen;
  }
}
