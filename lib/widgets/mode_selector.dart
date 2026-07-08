import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';

class ModeSelector extends StatelessWidget {
  final SearchMode selected;
  final ValueChanged<SearchMode> onChanged;

  const ModeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SegmentedButton<SearchMode>(
        segments: const [
          ButtonSegment(
            value: SearchMode.pattern,
            label: Text('תבנית'),
            icon: Icon(Icons.pattern),
          ),
          ButtonSegment(
            value: SearchMode.anagram,
            label: Text('אנגרמה'),
            icon: Icon(Icons.swap_horiz),
          ),
          ButtonSegment(
            value: SearchMode.contains,
            label: Text('מכיל'),
            icon: Icon(Icons.shuffle),
          ),
          ButtonSegment(
            value: SearchMode.prefix,
            label: Text('מתחיל ב'),
            icon: Icon(Icons.start),
          ),
        ],
        selected: {selected},
        onSelectionChanged: (Set<SearchMode> newSelection) {
          onChanged(newSelection.first);
        },
        style: ButtonStyle(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}
