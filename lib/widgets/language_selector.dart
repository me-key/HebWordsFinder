import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';

class LanguageSelector extends StatelessWidget {
  final AppLanguage selected;
  final ValueChanged<AppLanguage> onChanged;

  const LanguageSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SegmentedButton<AppLanguage>(
        segments: const [
          ButtonSegment(
            value: AppLanguage.hebrew,
            label: Text('עברית'),
          ),
          ButtonSegment(
            value: AppLanguage.english,
            label: Text('English'),
          ),
        ],
        selected: {selected},
        onSelectionChanged: (Set<AppLanguage> newSelection) {
          onChanged(newSelection.first);
        },
        style: const ButtonStyle(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}
