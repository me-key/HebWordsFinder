import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';

class ResultsList extends StatelessWidget {
  final List<String> results;
  final bool hasQuery;
  final SearchMode mode;
  final AppLanguage language;
  final bool wordsLoaded;
  final bool anagramIndexReady;

  const ResultsList({
    super.key,
    required this.results,
    required this.hasQuery,
    required this.mode,
    required this.language,
    required this.wordsLoaded,
    required this.anagramIndexReady,
  });

  bool get _isHebrew => language == AppLanguage.hebrew;

  String _emptyHint() {
    switch (mode) {
      case SearchMode.contains:
        return _isHebrew
            ? 'הכנס אותיות כדי למצוא מילים המכילות אותן'
            : 'Enter letters to find words containing them';
      case SearchMode.prefix:
        return _isHebrew
            ? 'הכנס אותיות כדי למצוא מילים המתחילות בהן'
            : 'Enter letters to find words starting with them';
      case SearchMode.pattern:
        return _isHebrew
            ? 'הכנס תבנית — השתמש ב־. למקום אות לא ידועה\nדוגמה: ש.ל.ם'
            : 'Enter a pattern — use . for an unknown letter\nExample: c.t';
      case SearchMode.anagram:
        return _isHebrew
            ? 'הכנס אותיות כדי למצוא מילים המשתמשות בדיוק באותן אותיות'
            : 'Enter letters to find words using exactly those letters';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textAlign = _isHebrew ? TextAlign.right : TextAlign.left;

    if (!wordsLoaded) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                _isHebrew ? 'טוען מילון...' : 'Loading dictionary...',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (mode == SearchMode.anagram && !anagramIndexReady) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                _isHebrew ? 'בונה אינדקס אנגרמות...' : 'Building anagram index...',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!hasQuery) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _emptyHint(),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off,
                size: 48,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 12),
              Text(
                _isHebrew ? 'לא נמצאו מילים' : 'No words found',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: results.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          title: Text(
            results[index],
            textAlign: textAlign,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      },
    );
  }
}
