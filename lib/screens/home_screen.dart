import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/mode_selector.dart';
import '../widgets/results_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> _allWords = [];
  List<String> _results = [];
  SearchMode _mode = SearchMode.pattern;
  final TextEditingController _controller = TextEditingController();
  bool _loading = true;
  bool _anagramIndexReady = false;
  bool _treatFinalsAsRegular = false;

  @override
  void initState() {
    super.initState();
    _loadDictionary();
    _controller.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onQueryChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadDictionary() async {
    final words = await DictionaryService.loadWords();
    setState(() {
      _allWords = words;
      _loading = false;
    });

    // Build the anagram index in the background; other modes work meanwhile.
    await DictionaryService.prepareAnagramIndex(words);
    if (!mounted) return;
    setState(() {
      _anagramIndexReady = true;
      if (_mode == SearchMode.anagram) {
        _results = _search();
      }
    });
  }

  List<String> _search() {
    return DictionaryService.search(
      _allWords,
      _controller.text,
      _mode,
      treatFinalsAsRegular: _treatFinalsAsRegular,
    );
  }

  void _onQueryChanged() {
    setState(() {
      _results = _search();
    });
  }

  void _onModeChanged(SearchMode mode) {
    setState(() {
      _mode = mode;
      _results = _search();
    });
  }

  void _onTreatFinalsChanged(bool value) {
    setState(() {
      _treatFinalsAsRegular = value;
      _results = _search();
    });
  }

  void _clearInput() {
    _controller.clear();
    setState(() => _results = []);
  }

  String _resultCountText() {
    final n = _results.length;
    if (n == 0) return '';
    if (n == 1) return 'נמצאה מילה אחת';
    return 'נמצאו $n מילים';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasQuery = _controller.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        title: const Text(
          'מוצא מילים',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Mode selector
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: ModeSelector(
                    selected: _mode,
                    onChanged: _onModeChanged,
                  ),
                ),

                // Treat final letters as regular letters
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: InkWell(
                      onTap: () => _onTreatFinalsChanged(!_treatFinalsAsRegular),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _treatFinalsAsRegular,
                            onChanged: (value) =>
                                _onTreatFinalsChanged(value ?? false),
                          ),
                          const Expanded(
                            child: Text(
                              'התייחס לאותיות סופיות כרגילות ',
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Search input
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    controller: _controller,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    autofocus: true,
                    style: const TextStyle(fontSize: 20),
                    decoration: InputDecoration(
                      hintText: _mode == SearchMode.pattern
                          ? 'דוגמה: ש.ל.ם'
                          : _mode == SearchMode.anagram
                              ? 'הכנס אותיות לערבוב...'
                              : 'הכנס אותיות...',
                      hintTextDirection: TextDirection.rtl,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: hasQuery
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: _clearInput,
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.4),
                    ),
                  ),
                ),

                // Result count
                if (hasQuery && _results.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Text(
                      _resultCountText(),
                      textAlign: TextAlign.right,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                // Results
                Expanded(
                  child: ResultsList(
                    results: _results,
                    hasQuery: hasQuery,
                    mode: _mode,
                    anagramIndexReady: _anagramIndexReady,
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: BannerAdWidget(),
                ),
              ],
            ),
    );
  }
}
