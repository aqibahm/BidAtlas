// lib/screens/favorites_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../widgets/notice_card.dart';
import '../models/notice.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late StorageService _storageService;
  List<Notice> _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initStorage();
  }

  Future<void> _initStorage() async {
    _storageService = await StorageService.getInstance();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favorites = _storageService.getFavorites();
    debugPrint('Loaded ${favorites.length} favorites');
    if (favorites.isNotEmpty) {
      final first = favorites.first;
      debugPrint('First favorite fields:');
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
    setState(() {
      _favorites = favorites;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        backgroundColor: AppTheme.navy,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _favorites.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.favorite_border, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No favorites yet',
                        style: TextStyle(fontSize: 24, color: Colors.grey),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Tap the heart icon on notices to add them here',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadFavorites,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _favorites.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: NoticeCard(notice: _favorites[index]),
                      );
                    },
                  ),
                ),
    );
  }
}