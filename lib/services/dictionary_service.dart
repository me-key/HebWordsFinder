import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum SearchMode { contains, prefix, pattern, anagram }

enum AppLanguage { hebrew, english }

const Map<String, String> _finalLetterEquivalents = {
  'ן': 'נ',
  'ם': 'מ',
  'ץ': 'צ',
  'ך': 'כ',
  'ף': 'פ',
};

/// Maps final letters (ן ם ץ ך ף) to their regular counterparts. Hebrew only.
String _normalizeFinals(String s) {
  final buffer = StringBuffer();
  for (final ch in s.split('')) {
    buffer.write(_finalLetterEquivalents[ch] ?? ch);
  }
  return buffer.toString();
}

List<String> _parseHebrewWords(String raw) {
  return raw
      .split('\n')
      .map((w) => w.trim())
      .where((w) => w.isNotEmpty)
      .toList();
}

final RegExp _alphaOnly = RegExp(r'^[A-Za-z]+$');

/// Parses the English wordlist: one quoted entry per line. Drops entries
/// that aren't plain alphabetic words (numbers, abbreviations like "&c",
/// hyphenated/compound forms), lowercases, and dedupes.
List<String> _parseEnglishWords(String raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final line in raw.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    final word = trimmed.length >= 2 && trimmed.startsWith('"') && trimmed.endsWith('"')
        ? trimmed.substring(1, trimmed.length - 1)
        : trimmed;
    if (!_alphaOnly.hasMatch(word)) continue;
    final lower = word.toLowerCase();
    if (seen.add(lower)) result.add(lower);
  }
  return result;
}

/// Precomputed search data for one language: sorted-letters -> words indexes
/// (one keyed on the raw word, one with Hebrew final letters normalized) plus
/// the normalized form of every word, aligned by index with the word list.
/// Top-level so it can run via [compute] in a background isolate.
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
  static final Map<AppLanguage, Map<String, List<String>>> _anagramIndex = {};
  static final Map<AppLanguage, Map<String, List<String>>> _anagramIndexNormalized = {};
  static final Map<AppLanguage, List<String>> _normalizedWords = {};

  /// Whether the background-built indexes are ready for this language.
  static bool isIndexReady(AppLanguage language) => _anagramIndex.containsKey(language);

  /// Builds the anagram indexes and the normalized-word cache for [language]
  /// in a background isolate, so it never blocks the UI thread. Other search
  /// modes remain usable while this runs.
  static Future<void> prepareIndex(AppLanguage language, List<String> words) async {
    final indexes = await compute(_buildSearchIndexes, words);
    _anagramIndex[language] = indexes.rawAnagram;
    _anagramIndexNormalized[language] = indexes.normalizedAnagram;
    _normalizedWords[language] = indexes.normalizedWords;
  }

  static Future<List<String>> loadWords(AppLanguage language) async {
    final assetPath = language == AppLanguage.hebrew
        ? 'assets/words_he.txt'
        : 'assets/words_en.csv';
    final raw = await rootBundle.loadString(assetPath);
    return language == AppLanguage.hebrew
        ? compute(_parseHebrewWords, raw)
        : compute(_parseEnglishWords, raw);
  }

  /// Words to compare against, aligned by index with [words]. Uses the
  /// precomputed cache when available so finals normalization never has to
  /// re-run on every keystroke; falls back to computing on the fly only for
  /// the brief window before the background index finishes.
  static List<String> _comparisonWords(
    AppLanguage language,
    List<String> words,
    bool treatFinalsAsRegular,
  ) {
    final needsNormalization = language == AppLanguage.hebrew && treatFinalsAsRegular;
    if (!needsNormalization) return words;
    final cached = _normalizedWords[language];
    if (cached != null && cached.length == words.length) return cached;
    return words.map(_normalizeFinals).toList();
  }

  /// Returns all words matching [query] under the given [mode] for
  /// [language]. When [treatFinalsAsRegular] is true (Hebrew only), final
  /// letters (ן ם ץ ך ף) are treated as equivalent to their regular
  /// counterparts (נ מ צ כ פ) on both sides of the comparison, so e.g.
  /// querying "שפנ" also matches "שפן". English queries are matched
  /// case-insensitively.
  static List<String> search(
    List<String> words,
    String query,
    SearchMode mode, {
    required AppLanguage language,
    bool treatFinalsAsRegular = false,
  }) {
    final q = query.trim();
    if (q.isEmpty) return [];

    final normalizeFinals = language == AppLanguage.hebrew && treatFinalsAsRegular;
    final effectiveQuery = language == AppLanguage.english
        ? q.toLowerCase()
        : (normalizeFinals ? _normalizeFinals(q) : q);

    switch (mode) {
      case SearchMode.prefix:
        final compareWords = _comparisonWords(language, words, treatFinalsAsRegular);
        final result = <String>[];
        for (var i = 0; i < words.length; i++) {
          if (compareWords[i].startsWith(effectiveQuery)) result.add(words[i]);
        }
        return result;

      case SearchMode.contains:
        // Word must contain every letter in the query (respecting multiplicity).
        // Spaces in the query are treated as letter separators and ignored.
        final letters = effectiveQuery.replaceAll(' ', '').split('');
        final compareWords = _comparisonWords(language, words, treatFinalsAsRegular);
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
        // '.' matches exactly one letter; everything else is literal.
        final regexStr =
            '^${effectiveQuery.split('').map((c) => c == '.' ? '.' : RegExp.escape(c)).join('')}\$';
        final regex = RegExp(regexStr);
        final compareWords = _comparisonWords(language, words, treatFinalsAsRegular);
        final result = <String>[];
        for (var i = 0; i < words.length; i++) {
          if (regex.hasMatch(compareWords[i])) result.add(words[i]);
        }
        return result;

      case SearchMode.anagram:
        // Word must use exactly the same letters as the query, no more, no less.
        if (!isIndexReady(language)) return const [];
        final key = (effectiveQuery.replaceAll(' ', '').split('')..sort()).join();
        final index = normalizeFinals
            ? _anagramIndexNormalized[language]!
            : _anagramIndex[language]!;
        return index[key] ?? const [];
    }
  }
}
