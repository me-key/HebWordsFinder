import 'package:flutter/material.dart';
import '../services/dictionary_service.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/language_selector.dart';
import '../widgets/mode_selector.dart';
import '../widgets/results_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Map<AppLanguage, List<String>> _wordsByLanguage = {};
  List<String> _results = [];
  AppLanguage _language = AppLanguage.hebrew;
  SearchMode _mode = SearchMode.pattern;
  final TextEditingController _controller = TextEditingController();
  bool _loading = true;
  bool _treatFinalsAsRegular = false;

  bool get _isHebrew => _language == AppLanguage.hebrew;

  @override
  void initState() {
    super.initState();
    _loadDictionaries();
    _controller.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onQueryChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadDictionaries() async {
    await Future.wait([
      _loadLanguage(AppLanguage.hebrew),
      _loadLanguage(AppLanguage.english),
    ]);
  }

  Future<void> _loadLanguage(AppLanguage language) async {
    final words = await DictionaryService.loadWords(language);
    if (!mounted) return;
    setState(() {
      _wordsByLanguage[language] = words;
      if (language == _language) _loading = false;
    });

    // Build the anagram index in the background; other modes work meanwhile.
    await DictionaryService.prepareIndex(language, words);
    if (!mounted) return;
    setState(() {
      if (_language == language && _mode == SearchMode.anagram) {
        _results = _search();
      }
    });
  }

  List<String> _search() {
    final words = _wordsByLanguage[_language] ?? const [];
    return DictionaryService.search(
      words,
      _controller.text,
      _mode,
      language: _language,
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

  void _onLanguageChanged(AppLanguage language) {
    setState(() {
      _language = language;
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

  String _hintText() {
    switch (_mode) {
      case SearchMode.pattern:
        return _isHebrew ? 'דוגמה: ש.ל.ם' : 'Example: c.t';
      case SearchMode.anagram:
        return _isHebrew ? 'הכנס אותיות לערבוב...' : 'Enter letters to shuffle...';
      case SearchMode.contains:
      case SearchMode.prefix:
        return _isHebrew ? 'הכנס אותיות...' : 'Enter letters...';
    }
  }

  String _resultCountText() {
    final n = _results.length;
    if (n == 0) return '';
    if (_isHebrew) {
      return n == 1 ? 'נמצאה מילה אחת' : 'נמצאו $n מילים';
    }
    return n == 1 ? 'Found 1 word' : 'Found $n words';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasQuery = _controller.text.trim().isNotEmpty;
    final textDirection = _isHebrew ? TextDirection.rtl : TextDirection.ltr;
    final textAlign = _isHebrew ? TextAlign.right : TextAlign.left;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        title: Text(
          _isHebrew ? 'מוצא מילים' : 'Word Finder',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Language selector
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Center(
                    child: LanguageSelector(
                      selected: _language,
                      onChanged: _onLanguageChanged,
                    ),
                  ),
                ),

                // Mode selector
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: ModeSelector(
                    selected: _mode,
                    language: _language,
                    onChanged: _onModeChanged,
                  ),
                ),

                // Treat final letters as regular letters (Hebrew only)
                if (_isHebrew)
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
                    textDirection: textDirection,
                    textAlign: textAlign,
                    autofocus: true,
                    style: const TextStyle(fontSize: 20),
                    decoration: InputDecoration(
                      hintText: _hintText(),
                      hintTextDirection: textDirection,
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
                      textAlign: textAlign,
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
                    language: _language,
                    wordsLoaded: _wordsByLanguage.containsKey(_language),
                    anagramIndexReady: DictionaryService.isIndexReady(_language),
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
