// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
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
        _wbService.search(keyword: keyword, rows: 15)
            .then(results.addAll).catchError((_) {}),
      if (_includeTED)
        _tedService.search(keyword: keyword, rows: 15)
            .then(results.addAll).catchError((_) {}),
    ]);

    results.sort((a, b) {
      if (a.deadline.isEmpty && b.deadline.isEmpty) return 0;
      if (a.deadline.isEmpty) return 1;
      if (b.deadline.isEmpty) return -1;
      return a.deadline.compareTo(b.deadline);
    });

    setState(() { _notices = results; _loading = false; });
  }

  Future<void> _saveKeyword() async {
    final kw = _lastKeyword.trim();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bid Atlas'),
        actions: [
          IconButton(
            icon:    const Icon(Icons.bookmark_outline),
            tooltip: 'Saved keywords',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SavedScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(),
          _buildSearchBar(),
          _buildToggles(),
          _buildQuickKeywords(),
          const Divider(height: 1),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildHeader() => Container(
    color: AppTheme.navy,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('🌐 Global Bid Atlas',
            style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text('World Bank · TED Europa — Live data',
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
        const SizedBox(height: 2),
        Text('Built by Aqib Ahmed, KPMG G&PS · Personal initiative',
            style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 10)),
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
            decoration:     const InputDecoration(
              hintText:   'Search by keyword...',
              prefixIcon: Icon(Icons.search, color: AppTheme.blue),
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
        FilterChip(
          label:         const Text('🌍 World Bank'),
          selected:      _includeWB,
          onSelected:    (v) => setState(() => _includeWB = v),
          selectedColor: AppTheme.blue.withOpacity(0.15),
          checkmarkColor: AppTheme.blue,
        ),
        const SizedBox(width: 8),
        FilterChip(
          label:         const Text('🇪🇺 TED Europa'),
          selected:      _includeTED,
          onSelected:    (v) => setState(() => _includeTED = v),
          selectedColor: AppTheme.tedBlue.withOpacity(0.15),
          checkmarkColor: AppTheme.tedBlue,
        ),
        const Spacer(),
        if (_lastKeyword.isNotEmpty)
          TextButton.icon(
            icon:      const Icon(Icons.bookmark_add_outlined, size: 16),
            label:     const Text('Save'),
            onPressed: _saveKeyword,
          ),
      ],
    ),
  );

  Widget _buildQuickKeywords() => SizedBox(
    height: 38,
    child: ListView.separated(
      scrollDirection:  Axis.horizontal,
      padding:          const EdgeInsets.symmetric(horizontal: 16),
      itemCount:        _quickKeywords.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder:      (_, i) => ActionChip(
        label:           Text(_quickKeywords[i]),
        backgroundColor: AppTheme.lightBlue,
        labelStyle:      const TextStyle(fontSize: 12, color: AppTheme.navy),
        onPressed: () {
          _controller.text = _quickKeywords[i];
          _search(_quickKeywords[i]);
        },
      ),
    ),
  );

  Widget _buildResults() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_notices.isEmpty) return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(
            _lastKeyword.isEmpty
                ? 'Search for a keyword to get started'
                : 'No results found for "$_lastKeyword"',
            style: TextStyle(color: Colors.grey[500]),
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
            '${_notices.length} notices'
            '${_lastKeyword.isNotEmpty ? ' for "$_lastKeyword"' : ''}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount:   _notices.length,
            itemBuilder: (_, i) => NoticeCard(notice: _notices[i]),
            padding:     const EdgeInsets.only(bottom: 24),
          ),
        ),
      ],
    );
  }
}
