// lib/screens/saved_screen.dart

import 'package:flutter/material.dart';
import '../models/saved_keyword.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late StorageService _storage;
  final NotificationService _notifications = NotificationService();
  List<SavedKeyword>  _keywords = [];
  bool _loaded = false;
  bool _notificationsEnabled = false;

  @override
  void initState() {
    super.initState();
    _load();
    _checkNotificationStatus();
  }

  Future<void> _load() async {
    _storage  = await StorageService.getInstance();
    setState(() {
      _keywords = _storage.getSavedKeywords().reversed.toList();
      _loaded   = true;
    });
  }

  Future<void> _checkNotificationStatus() async {
    final enabled = await _notifications.areNotificationsEnabled();
    if (mounted) {
      setState(() => _notificationsEnabled = enabled);
    }
  }

  Future<void> _requestPermissions() async {
    await _notifications.requestPermissions();
    await _checkNotificationStatus();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_notificationsEnabled 
            ? 'Notifications enabled!' 
            : 'Please enable notifications in your device settings.'),
          backgroundColor: _notificationsEnabled ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  Future<void> _toggleAlert(SavedKeyword kw) async {
    await _storage.updateKeyword(kw.copyWith(alertEnabled: !kw.alertEnabled));
    _load();
  }

  Future<void> _delete(SavedKeyword kw) async {
    await _storage.deleteKeyword(kw.keyword);
    _load();
  }

  Future<void> _testNotification() async {
    try {
      await _notifications.testNotification();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test notification sent!'),
            backgroundColor: Colors.blue,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send test notification: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _simulateAlerts() async {
    try {
      await _notifications.simulateAlerts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alert simulation complete! Check notifications.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Alert simulation failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Keywords'),
        actions: [
          IconButton(
            icon: Icon(
              _notificationsEnabled ? Icons.notifications : Icons.notifications_off,
              color: _notificationsEnabled ? null : Colors.orange,
            ),
            tooltip: _notificationsEnabled 
              ? 'Notifications enabled' 
              : 'Tap to enable notifications',
            onPressed: _notificationsEnabled ? null : _requestPermissions,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active),
            tooltip: 'Test notification',
            onPressed: _testNotification,
          ),
          IconButton(
            icon: const Icon(Icons.play_arrow),
            tooltip: 'Test Alerts',
            onPressed: _simulateAlerts,
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _keywords.isEmpty
              ? _buildEmpty()
              : ListView.builder(
                  padding:     const EdgeInsets.symmetric(vertical: 8),
                  itemCount:   _keywords.length,
                  itemBuilder: (_, i) => _KeywordTile(
                    keyword:      _keywords[i],
                    onToggle:     () => _toggleAlert(_keywords[i]),
                    onDelete:     () => _confirmDelete(context, _keywords[i]),
                  ),
                ),
    );
  }

  Widget _buildEmpty() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.bookmark_border, size: 56, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text('No saved keywords yet',
            style: TextStyle(color: Colors.grey[500], fontSize: 15)),
        const SizedBox(height: 6),
        Text('Search and tap Save to track a keyword',
            style: TextStyle(color: Colors.grey[400], fontSize: 12)),
        const SizedBox(height: 16),
        Text('Use the ▶️ button to test alerts',
            style: TextStyle(color: AppTheme.blue, fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    ),
  );

  void _confirmDelete(BuildContext context, SavedKeyword kw) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title:   const Text('Remove keyword?'),
        content: Text('Remove "${kw.keyword}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () { Navigator.pop(context); _delete(kw); },
            style:     TextButton.styleFrom(foregroundColor: Colors.red),
            child:     const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

class _KeywordTile extends StatelessWidget {
  final SavedKeyword keyword;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _KeywordTile({
    required this.keyword,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width:  40, height: 40,
          decoration: BoxDecoration(
            color:        AppTheme.lightBlue,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.search, color: AppTheme.blue, size: 20),
        ),
        title: Text(keyword.keyword,
            style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.navy)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              children: keyword.sources.map((s) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color:        AppTheme.lightBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(s, style: const TextStyle(fontSize: 10, color: AppTheme.navy)),
              )).toList(),
            ),
            const SizedBox(height: 4),
            Row(children: [
              Icon(
                keyword.alertEnabled
                    ? Icons.notifications_active
                    : Icons.notifications_off,
                size:  12,
                color: keyword.alertEnabled ? AppTheme.blue : Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                keyword.alertEnabled ? 'Alerts on' : 'Alerts off',
                style: TextStyle(
                  fontSize: 11,
                  color: keyword.alertEnabled ? AppTheme.blue : Colors.grey,
                ),
              ),
            ]),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon:    Icon(
                keyword.alertEnabled
                    ? Icons.notifications_active
                    : Icons.notifications_off_outlined,
                size: 20,
              ),
              color:   keyword.alertEnabled ? AppTheme.blue : Colors.grey,
              onPressed: onToggle,
              tooltip: keyword.alertEnabled ? 'Disable alerts' : 'Enable alerts',
            ),
            IconButton(
              icon:      const Icon(Icons.delete_outline, size: 20),
              color:     Colors.red[300],
              onPressed: onDelete,
              tooltip:   'Remove',
            ),
          ],
        ),
      ),
    );
  }
}