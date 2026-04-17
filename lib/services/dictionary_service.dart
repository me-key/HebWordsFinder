import 'package:flutter/services.dart';

enum SearchMode { contains, prefix, pattern }

class DictionaryService {
  static Future<List<String>> loadWords() async {
    final raw = await rootBundle.loadString('assets/words_he.txt');
    return raw
        .split('\n')
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty)
        .toList();
  }

  /// Returns all words matching [query] under the given [mode].
  static List<String> search(
    List<String> words,
    String query,
    SearchMode mode,
  ) {
    final q = query.trim();
    if (q.isEmpty) return [];

    switch (mode) {
      case SearchMode.prefix:
        return words.where((w) => w.startsWith(q)).toList();

      case SearchMode.contains:
        // Word must contain every letter in the query (respecting multiplicity).
        // Spaces in the query are treated as letter separators and ignored.
        final letters = q.replaceAll(' ', '').split('');
        return words.where((word) {
          final remaining = word.split('');
          for (final letter in letters) {
            final idx = remaining.indexOf(letter);
            if (idx == -1) return false;
            remaining.removeAt(idx);
          }
          return true;
        }).toList();

      case SearchMode.pattern:
        // '_' matches exactly one Hebrew letter; everything else is literal.
        final regexStr =
            '^${q.split('').map((c) => c == '.' ? '.' : RegExp.escape(c)).join('')}\$';
        final regex = RegExp(regexStr);
        return words.where((w) => regex.hasMatch(w)).toList();
    }
  }
}
