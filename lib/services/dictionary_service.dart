import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum SearchMode { contains, prefix, pattern, anagram }

const Map<String, String> _finalLetterEquivalents = {
  'ן': 'נ',
  'ם': 'מ',
  'ץ': 'צ',
  'ך': 'כ',
  'ף': 'פ',
};

/// Maps final letters (ן ם ץ ך ף) to their regular counterparts.
String _normalizeFinals(String s) {
  final buffer = StringBuffer();
  for (final ch in s.split('')) {
    buffer.write(_finalLetterEquivalents[ch] ?? ch);
  }
  return buffer.toString();
}

/// Precomputed search data: sorted-letters -> words indexes (one keyed on the
/// raw word, one with final letters normalized) plus the normalized form of
/// every word, aligned by index with the original word list. Top-level so it
/// can run via [compute] in a background isolate without blocking the UI
/// thread, and so none of this needs recomputing on every keystroke.
class _SearchIndexes {
  _SearchIndexes(this.rawAnagram, this.normalizedAnagram, this.normalizedWords);

  final Map<String, List<String>> rawAnagram;
  final Map<String, List<String>> normalizedAnagram;
  final List<String> normalizedWords;
}

_SearchIndexes _buildSearchIndexes(List<String> words) {
  final rawAnagram = <String, List<String>>{};
  final normalizedAnagram = <String, List<String>>{};
  final normalizedWords = List<String>.filled(words.length, '');
  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    final rawKey = (word.split('')..sort()).join();
    rawAnagram.putIfAbsent(rawKey, () => []).add(word);

    final normWord = _normalizeFinals(word);
    normalizedWords[i] = normWord;
    final normKey = (normWord.split('')..sort()).join();
    normalizedAnagram.putIfAbsent(normKey, () => []).add(word);
  }
  return _SearchIndexes(rawAnagram, normalizedAnagram, normalizedWords);
}

class DictionaryService {
  static List<String>? _indexSource;
  static Map<String, List<String>>? _anagramIndex;
  static Map<String, List<String>>? _anagramIndexNormalized;
  static List<String>? _normalizedWords;

  /// Whether the background-built indexes are ready for this word list.
  static bool isAnagramIndexReady(List<String> words) =>
      identical(_indexSource, words) && _anagramIndex != null;

  /// Builds the anagram indexes and the normalized-word cache in a
  /// background isolate, so it never blocks the UI thread. Other search
  /// modes remain usable while this runs.
  static Future<void> prepareAnagramIndex(List<String> words) async {
    final indexes = await compute(_buildSearchIndexes, words);
    _indexSource = words;
    _anagramIndex = indexes.rawAnagram;
    _anagramIndexNormalized = indexes.normalizedAnagram;
    _normalizedWords = indexes.normalizedWords;
  }

  static Future<List<String>> loadWords() async {
    final raw = await rootBundle.loadString('assets/words_he.txt');
    return raw
        .split('\n')
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty)
        .toList();
  }

  /// Words to compare against, aligned by index with [words]. Uses the
  /// precomputed cache when available so finals normalization never has to
  /// re-run on every keystroke; falls back to computing on the fly only for
  /// the brief window before the background index finishes.
  static List<String> _comparisonWords(List<String> words, bool treatFinalsAsRegular) {
    if (!treatFinalsAsRegular) return words;
    if (identical(_indexSource, words) && _normalizedWords != null) {
      return _normalizedWords!;
    }
    return words.map(_normalizeFinals).toList();
  }

  /// Returns all words matching [query] under the given [mode]. When
  /// [treatFinalsAsRegular] is true, final letters (ן ם ץ ך ף) are treated as
  /// equivalent to their regular counterparts (נ מ צ כ פ) on both sides of
  /// the comparison, so e.g. querying "שפנ" also matches "שפן".
  static List<String> search(
    List<String> words,
    String query,
    SearchMode mode, {
    bool treatFinalsAsRegular = false,
  }) {
    final q = query.trim();
    if (q.isEmpty) return [];

    final effectiveQuery = treatFinalsAsRegular ? _normalizeFinals(q) : q;

    switch (mode) {
      case SearchMode.prefix:
        final compareWords = _comparisonWords(words, treatFinalsAsRegular);
        final result = <String>[];
        for (var i = 0; i < words.length; i++) {
          if (compareWords[i].startsWith(effectiveQuery)) result.add(words[i]);
        }
        return result;

      case SearchMode.contains:
        // Word must contain every letter in the query (respecting multiplicity).
        // Spaces in the query are treated as letter separators and ignored.
        final letters = effectiveQuery.replaceAll(' ', '').split('');
        final compareWords = _comparisonWords(words, treatFinalsAsRegular);
        final result = <String>[];
        for (var i = 0; i < words.length; i++) {
          final remaining = compareWords[i].split('');
          var matched = true;
          for (final letter in letters) {
            final idx = remaining.indexOf(letter);
            if (idx == -1) {
              matched = false;
              break;
            }
            remaining.removeAt(idx);
          }
          if (matched) result.add(words[i]);
        }
        return result;

      case SearchMode.pattern:
        // '_' matches exactly one Hebrew letter; everything else is literal.
        final regexStr =
            '^${effectiveQuery.split('').map((c) => c == '.' ? '.' : RegExp.escape(c)).join('')}\$';
        final regex = RegExp(regexStr);
        final compareWords = _comparisonWords(words, treatFinalsAsRegular);
        final result = <String>[];
        for (var i = 0; i < words.length; i++) {
          if (regex.hasMatch(compareWords[i])) result.add(words[i]);
        }
        return result;

      case SearchMode.anagram:
        // Word must use exactly the same letters as the query, no more, no less.
        if (!isAnagramIndexReady(words)) return const [];
        final key = (effectiveQuery.replaceAll(' ', '').split('')..sort()).join();
        final index = treatFinalsAsRegular ? _anagramIndexNormalized! : _anagramIndex!;
        return index[key] ?? const [];
    }
  }
}
