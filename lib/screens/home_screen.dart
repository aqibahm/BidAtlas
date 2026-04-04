// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../models/notice.dart';
import '../models/saved_keyword.dart';
import '../services/world_bank_service.dart';
import '../services/ted_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/notice_card.dart';
import 'saved_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller  = TextEditingController();
  final _wbService   = WorldBankService();
  final _tedService  = TEDService();

  List<Notice> _notices = [];
  bool         _loading = false;
  String       _lastKeyword = '';
  bool         _includeWB  = true;
  bool         _includeTED = true;
  double       _resultsPerSource = 15.0;
  String       _sortBy = 'deadline'; // 'deadline' or 'published'
  String?      _selectedCountry; // null means show all countries
  bool         _showExpiringSoon = false; // filter for notices expiring ≤14 days
  bool         _showFavoritesOnly = false; // filter to show only favorited notices

  late StorageService _storage;

  final _quickKeywords = [
    'governance', 'capacity building', 'health',
    'climate', 'infrastructure', 'education',
    'digital government', 'public financial management',
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _storage = await StorageService.getInstance();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String keyword) async {
    setState(() { _loading = true; _lastKeyword = keyword; });

    final results = <Notice>[];
    await Future.wait([
      if (_includeWB)
        _wbService.search(keyword: keyword, rows: _resultsPerSource.toInt())
            .then(results.addAll).catchError((_) {}),
      if (_includeTED)
        _tedService.search(keyword: keyword, rows: _resultsPerSource.toInt())
            .then(results.addAll).catchError((_) {}),
    ]);

    _sortResults();

    if (results.isNotEmpty) {
      final first = results.first;
      debugPrint('First search result fields:');
      debugPrint('  title: ${first.title}');
      debugPrint('  description: ${first.description.length} chars');
      debugPrint('  agency: ${first.agency}');
      debugPrint('  amount: ${first.amount}');
      debugPrint('  deadline: ${first.deadline}');
      debugPrint('  publicationDate: ${first.publicationDate}');
      debugPrint('  procedureType: ${first.procedureType}');
      debugPrint('  awardCriteria: ${first.awardCriteria}');
      debugPrint('  mainActivity: ${first.mainActivity}');
      debugPrint('  contactPoint: ${first.contactPoint}');
      debugPrint('  contactEmail: ${first.contactEmail}');
    }

    setState(() { _notices = results; _loading = false; });
  }

  Future<void> _saveKeyword() async {
    final kw = _controller.text.trim();
    if (kw.isEmpty) return;

    if (_storage.isKeywordSaved(kw)) {
      _showSnack('"$kw" is already saved');
      return;
    }

    await _storage.saveKeyword(SavedKeyword(
      keyword: kw,
      savedAt: DateTime.now(),
      sources: [
        if (_includeWB)  'World Bank',
        if (_includeTED) 'TED Europa',
      ],
    ));
    _showSnack('"$kw" saved with alerts 🔔', color: AppTheme.blue);
  }

  void _showSnack(String msg, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
    ));
  }

  void _changeSort(String sortBy) {
    setState(() => _sortBy = sortBy);
    _sortResults();
  }

  void _sortResults() {
    setState(() {
      _notices.sort((a, b) {
        // For now, both options sort by deadline
        // TODO: Implement different sorting for published date
        if (a.deadline.isEmpty && b.deadline.isEmpty) return 0;
        if (a.deadline.isEmpty) return 1;
        if (b.deadline.isEmpty) return -1;
        return a.deadline.compareTo(b.deadline);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BidAtlas'),
        backgroundColor: AppTheme.navy,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildFiltersExpansionTile(),
            _buildQuickKeywords(),
            const Divider(height: 1),
            Expanded(child: _buildResults()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppTheme.navy,
          AppTheme.navy,
          Colors.white,
        ],
        stops: [0.0, 0.7, 1.0],
      ),
    ),
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.public, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              const Text('Global Procurement Notice Tracker',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('World Bank · TED Europa — Live data',
              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
        ),
      ],
    ),
  );

  Widget _buildSearchBar() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller:     _controller,
            textInputAction: TextInputAction.search,
            onSubmitted:    _search,
            decoration: InputDecoration(
              hintText:   'Search by keyword...',
              prefixIcon: Icon(Icons.search, color: AppTheme.blue),
              suffixIcon: IconButton(
                icon: const Icon(Icons.bookmark_add_outlined),
                onPressed: _controller.text.trim().isNotEmpty ? _saveKeyword : null,
                tooltip: _controller.text.trim().isNotEmpty ? 'Save search' : null,
                color: _controller.text.trim().isNotEmpty ? AppTheme.blue : Colors.grey[400],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () => _search(_controller.text),
          child:     const Text('Search'),
        ),
      ],
    ),
  );

  Widget _buildToggles() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    child: Row(
      children: [
        Text(
          'Source:',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilterChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_balance, size: 16),
                const SizedBox(width: 4),
                const Text('World Bank'),
              ],
            ),
            selected:      _includeWB,
            onSelected:    (v) => setState(() => _includeWB = v),
            selectedColor: AppTheme.blue.withOpacity(0.15),
            checkmarkColor: AppTheme.blue,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilterChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.flag, size: 16),
                const SizedBox(width: 4),
                const Text('TED Europa'),
              ],
            ),
            selected:      _includeTED,
            onSelected:    (v) => setState(() => _includeTED = v),
            selectedColor: AppTheme.tedBlue.withOpacity(0.15),
            checkmarkColor: AppTheme.tedBlue,
          ),
        ),
      ],
    ),
  );

  Widget _buildSortOptions() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        Text(
          'Sort by:',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilterChip(
            label:         const Text('Deadline'),
            selected:      _sortBy == 'deadline',
            onSelected:    (v) => v ? _changeSort('deadline') : null,
            selectedColor: AppTheme.navy.withOpacity(0.1),
            checkmarkColor: AppTheme.navy,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilterChip(
            label:         const Text('Published Date'),
            selected:      _sortBy == 'published',
            onSelected:    (v) => v ? _changeSort('published') : null,
            selectedColor: AppTheme.navy.withOpacity(0.1),
            checkmarkColor: AppTheme.navy,
          ),
        ),
      ],
    ),
  );

  Widget _buildCountryFilter() {
    // Get unique countries from current notices
    final countries = _notices
        .map((n) => n.country)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    if (countries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Text(
            'Country:',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButton<String?>(
                value: _selectedCountry,
                hint: const Text('All countries', style: TextStyle(fontSize: 14)),
                isExpanded: true,
                underline: const SizedBox.shrink(),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All countries'),
                  ),
                  ...countries.map((country) => DropdownMenuItem<String?>(
                    value: country,
                    child: Text(country, style: const TextStyle(fontSize: 14)),
                  )),
                ],
                onChanged: (value) => setState(() => _selectedCountry = value),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiringSoonFilter() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        Text(
          'Urgency:',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilterChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule, size: 16),
                const SizedBox(width: 4),
                const Text('Expiring Soon (≤14 days)'),
              ],
            ),
            selected:      _showExpiringSoon,
            onSelected:    (v) => setState(() => _showExpiringSoon = v),
            selectedColor: AppTheme.warnAmber.withOpacity(0.15),
            checkmarkColor: AppTheme.warnAmber,
          ),
        ),
      ],
    ),
  );

  Widget _buildFavoritesFilter() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        Text(
          'Favorites:',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilterChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.favorite, size: 16),
                const SizedBox(width: 4),
                const Text('Show Favorites Only'),
              ],
            ),
            selected:      _showFavoritesOnly,
            onSelected:    (v) => setState(() => _showFavoritesOnly = v),
            selectedColor: Colors.red.withOpacity(0.15),
            checkmarkColor: Colors.red,
          ),
        ),
      ],
    ),
  );

  Widget _buildResultsSlider() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Results per source: ${_resultsPerSource.toInt()}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        Slider(
          value: _resultsPerSource,
          min: 5,
          max: 50,
          divisions: 9,
          label: _resultsPerSource.toInt().toString(),
          onChanged: (value) => setState(() => _resultsPerSource = value),
        ),
      ],
    ),
  );

  Widget _buildFiltersExpansionTile() => ExpansionTile(
    title: Text(
      'Filters & Options',
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppTheme.navy,
      ),
    ),
    children: [
      _buildToggles(),
      _buildSortOptions(),
      _buildCountryFilter(),
      _buildFavoritesFilter(),
      _buildExpiringSoonFilter(),
      _buildResultsSlider(),
    ],
    initiallyExpanded: false,
    collapsedBackgroundColor: Colors.grey[50],
    backgroundColor: Colors.grey[50],
    collapsedIconColor: AppTheme.navy,
    iconColor: AppTheme.navy,
  );

  Widget _buildQuickKeywords() => Container(
    margin: const EdgeInsets.only(top: 8, bottom: 8),
    child: SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection:  Axis.horizontal,
        padding:          const EdgeInsets.symmetric(horizontal: 16),
        itemCount:        _quickKeywords.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder:      (_, i) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ActionChip(
            label:           Text(_quickKeywords[i]),
            backgroundColor: AppTheme.lightBlue,
            labelStyle:      const TextStyle(fontSize: 12, color: AppTheme.navy),
            onPressed: () {
              _controller.text = _quickKeywords[i];
              _search(_quickKeywords[i]);
            },
          ),
        ),
      ),
    ),
  );

  Widget _buildResults() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    // Filter notices by selected country and expiring soon
    final filteredNotices = _notices.where((notice) {
      // Favorites filter
      if (_showFavoritesOnly && !_storage.isFavorite(notice.id)) {
        return false;
      }
      // Country filter
      if (_selectedCountry != null && notice.country != _selectedCountry) {
        return false;
      }
      // Expiring soon filter (≤14 days)
      if (_showExpiringSoon) {
        final daysUntilDeadline = notice.daysUntilDeadline;
        if (daysUntilDeadline == null || daysUntilDeadline > 14 || daysUntilDeadline < 0) {
          return false;
        }
      }
      return true;
    }).toList();

    if (filteredNotices.isEmpty) return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, size: 40, color: Colors.grey[300]),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _lastKeyword.isEmpty
                  ? 'Search for a keyword to get started'
                  : _selectedCountry != null
                      ? 'No results found for "$_lastKeyword" in $_selectedCountry'
                      : 'No results found for "$_lastKeyword"',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(
            _lastKeyword.isNotEmpty
                ? 'Results for "${_lastKeyword}" - ${filteredNotices.length} results'
                    '${_selectedCountry != null ? ' in $_selectedCountry' : ''}'
                    '${_showExpiringSoon ? ' (expiring soon)' : ''}'
                : '${filteredNotices.length} notices'
                    '${_selectedCountry != null ? ' in $_selectedCountry' : ''}'
                    '${_showExpiringSoon ? ' (expiring soon)' : ''}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount:   filteredNotices.length,
            itemBuilder: (_, i) => NoticeCard(notice: filteredNotices[i]),
            padding:     const EdgeInsets.only(bottom: 24),
          ),
        ),
      ],
    );
  }
}
