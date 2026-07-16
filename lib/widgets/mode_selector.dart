import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';

class ModeSelector extends StatelessWidget {
  final SearchMode selected;
  final AppLanguage language;
  final ValueChanged<SearchMode> onChanged;

  const ModeSelector({
    super.key,
    required this.selected,
    required this.language,
    required this.onChanged,
  });

  String _label(SearchMode mode) {
    final isHebrew = language == AppLanguage.hebrew;
    switch (mode) {
      case SearchMode.pattern:
        return isHebrew ? 'תבנית' : 'Pattern';
      case SearchMode.anagram:
        return isHebrew ? 'אנגרמה' : 'Anagram';
      case SearchMode.contains:
        return isHebrew ? 'מכיל' : 'Contains';
      case SearchMode.prefix:
        return isHebrew ? 'מתחיל ב' : 'Starts with';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textDirection =
        language == AppLanguage.hebrew ? TextDirection.rtl : TextDirection.ltr;
    return Directionality(
      textDirection: textDirection,
      child: SegmentedButton<SearchMode>(
        segments: [
          ButtonSegment(
            value: SearchMode.pattern,
            label: Text(_label(SearchMode.pattern)),
            icon: const Icon(Icons.pattern),
          ),
          ButtonSegment(
            value: SearchMode.anagram,
            label: Text(_label(SearchMode.anagram)),
            icon: const Icon(Icons.swap_horiz),
          ),
          ButtonSegment(
            value: SearchMode.contains,
            label: Text(_label(SearchMode.contains)),
            icon: const Icon(Icons.shuffle),
          ),
          ButtonSegment(
            value: SearchMode.prefix,
            label: Text(_label(SearchMode.prefix)),
            icon: const Icon(Icons.start),
          ),
        ],
        selected: {selected},
        onSelectionChanged: (Set<SearchMode> newSelection) {
          onChanged(newSelection.first);
        },
        style: const ButtonStyle(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}
