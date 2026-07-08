import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';

class ResultsList extends StatelessWidget {
  final List<String> results;
  final bool hasQuery;
  final SearchMode mode;
  final bool anagramIndexReady;

  const ResultsList({
    super.key,
    required this.results,
    required this.hasQuery,
    required this.mode,
    required this.anagramIndexReady,
  });

  String _emptyHint() {
    switch (mode) {
      case SearchMode.contains:
        return 'הכנס אותיות כדי למצוא מילים המכילות אותן';
      case SearchMode.prefix:
        return 'הכנס אותיות כדי למצוא מילים המתחילות בהן';
      case SearchMode.pattern:
        return 'הכנס תבנית — השתמש ב־. למקום אות לא ידועה\nדוגמה: ש.ל.ם';
      case SearchMode.anagram:
        return 'הכנס אותיות כדי למצוא מילים המשתמשות בדיוק באותן אותיות';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                'בונה אינדקס אנגרמות...',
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
                'לא נמצאו מילים',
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
            textAlign: TextAlign.right,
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
