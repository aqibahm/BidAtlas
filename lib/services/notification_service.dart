// lib/services/notification_service.dart

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/saved_keyword.dart';
import 'world_bank_service.dart';
import 'ted_service.dart';

const _taskName    = 'procurement_alert_check';
const _channelId   = 'procurement_alerts';
const _channelName = 'Procurement Alerts';
const _kSaved      = 'saved_keywords';
const _kCache      = 'notice_cache_';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, _) async {
    debugPrint('Background task started: $taskName');
    
    if (taskName != _taskName) {
      debugPrint('Wrong task name: $taskName, expected: $_taskName');
      return true;
    }

    final prefs     = await SharedPreferences.getInstance();
    final raw       = prefs.getStringList(_kSaved) ?? [];
    debugPrint('Found ${raw.length} saved keywords');
    
    final keywords  = raw
        .map((s) {
          try {
            return SavedKeyword.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<SavedKeyword>()
        .toList();

    debugPrint('Parsed ${keywords.length} valid keywords');
    debugPrint('Enabled keywords: ${keywords.where((k) => k.alertEnabled).length}');

    final plugin = FlutterLocalNotificationsPlugin();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios     = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    final initResult = await plugin.initialize(const InitializationSettings(android: android, iOS: ios));
    debugPrint('Background plugin initialized: $initResult');
    
    // Note: We can't check notification permissions in background on iOS
    // We'll proceed with showing notifications and handle any failures

    final wbService  = WorldBankService();
    final tedService = TEDService();

    for (final kw in keywords) {
      if (!kw.alertEnabled) continue;

      final cacheKey = '$_kCache${kw.keyword}';
      final lastIds  = (prefs.getString(cacheKey) ?? '').split(',').toSet();

      final notices = <String>[];
      String firstTitle = '';

      try {
        if (kw.sources.contains('World Bank')) {
          final r = await wbService.search(keyword: kw.keyword, rows: 10);
          for (final n in r) {
            if (!lastIds.contains(n.id)) {
              notices.add(n.id);
              if (firstTitle.isEmpty) firstTitle = n.title;
            }
          }
        }
        if (kw.sources.contains('TED Europa')) {
          final r = await tedService.search(keyword: kw.keyword, rows: 10);
          for (final n in r) {
            if (!lastIds.contains(n.id)) {
              notices.add(n.id);
              if (firstTitle.isEmpty) firstTitle = n.title;
            }
          }
        }
      } catch (_) {}

      if (notices.isNotEmpty) {
        debugPrint('Found ${notices.length} new notices for keyword: ${kw.keyword}');
        debugPrint('First title: $firstTitle');
        
        final notificationId = kw.keyword.hashCode;
        final title = '${notices.length} new notice${notices.length > 1 ? 's' : ''} — ${kw.keyword}';
        
        debugPrint('Showing notification ID: $notificationId, Title: $title');
        
        await plugin.show(
          notificationId,
          title,
          firstTitle,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId, _channelName,
              importance: Importance.high,
              priority:   Priority.high,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              sound: 'default',
            ),
          ),
        );
        
        debugPrint('Notification shown successfully');
        
        // Update cache
        final updated = {...lastIds, ...notices};
        await prefs.setString(cacheKey, updated.join(','));
        debugPrint('Cache updated for ${kw.keyword}');
      } else {
        debugPrint('No new notices found for keyword: ${kw.keyword}');
      }
    }

    debugPrint('Background task completed successfully');
    return true;
  });
}

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _permissionsGranted = false;

  Future<void> init() async {
    debugPrint('Initializing notification service...');
    
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios     = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    final initResult = await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification tapped: ${response.payload}');
      },
      onDidReceiveBackgroundNotificationResponse: (NotificationResponse response) {
        debugPrint('Background notification tapped: ${response.payload}');
      },
    );
    debugPrint('Notification plugin initialized: $initResult');

    debugPrint('Initializing WorkManager...');
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: true); // Changed to debug mode
    debugPrint('WorkManager initialized');

    debugPrint('Registering periodic task...');
    await Workmanager().registerPeriodicTask(
      _taskName, _taskName,
      frequency:   const Duration(hours: 1), // Changed to 1 hour for better iOS compatibility
      constraints: Constraints(networkType: NetworkType.connected),
    );
    debugPrint('Periodic task registered');
  }

  Future<bool> areNotificationsEnabled() async {
    // For iOS, we can't reliably check current permission status,
    // so we return the stored permission status from the last request
    return _permissionsGranted;
  }

  Future<void> requestPermissions() async {
    try {
      final iosResult = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      
      final androidResult = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      
      debugPrint('Notification permissions - iOS: $iosResult, Android: $androidResult');
      
      // Store permission status
      _permissionsGranted = (iosResult ?? false) || (androidResult ?? false);
      debugPrint('Permissions granted: $_permissionsGranted');
      
    } catch (e) {
      debugPrint('Error requesting notification permissions: $e');
      _permissionsGranted = false;
    }
  }

  Future<void> testNotification() async {
    debugPrint('Testing notification...');
    
    try {
      await _plugin.show(
        999,
        'Test Notification',
        'This is a test notification from BidAtlas',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId, _channelName,
            importance: Importance.high,
            priority:   Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'default',
          ),
        ),
      );
      debugPrint('Test notification sent');
    } catch (e) {
      debugPrint('Error sending test notification: $e');
    }
  }

  Future<void> checkForNewNotices() async {
    debugPrint('Checking for new notices...');
    
    final prefs     = await SharedPreferences.getInstance();
    final raw       = prefs.getStringList(_kSaved) ?? [];
    final keywords  = raw
        .map((s) {
          try {
            return SavedKeyword.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<SavedKeyword>()
        .toList();

    debugPrint('Found ${keywords.length} keywords, ${keywords.where((k) => k.alertEnabled).length} enabled');

    final wbService  = WorldBankService();
    final tedService = TEDService();
    int totalNewNotices = 0;

    for (final kw in keywords) {
      if (!kw.alertEnabled) continue;

      final cacheKey = '$_kCache${kw.keyword}';
      final lastIds  = (prefs.getString(cacheKey) ?? '').split(',').toSet();

      final notices = <String>[];
      String firstTitle = '';

      try {
        if (kw.sources.contains('World Bank')) {
          final r = await wbService.search(keyword: kw.keyword, rows: 10);
          for (final n in r) {
            if (!lastIds.contains(n.id)) {
              notices.add(n.id);
              if (firstTitle.isEmpty) firstTitle = n.title;
            }
          }
        }
        if (kw.sources.contains('TED Europa')) {
          final r = await tedService.search(keyword: kw.keyword, rows: 10);
          for (final n in r) {
            if (!lastIds.contains(n.id)) {
              notices.add(n.id);
              if (firstTitle.isEmpty) firstTitle = n.title;
            }
          }
        }
      } catch (e) {
        debugPrint('Error checking notices for ${kw.keyword}: $e');
      }

      if (notices.isNotEmpty) {
        debugPrint('Found ${notices.length} new notices for ${kw.keyword}');
        totalNewNotices += notices.length;
        
        await _plugin.show(
          kw.keyword.hashCode,
          '${notices.length} new notice${notices.length > 1 ? 's' : ''} — ${kw.keyword}',
          firstTitle,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId, _channelName,
              importance: Importance.high,
              priority:   Priority.high,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              sound: 'default',
            ),
          ),
        );
        
        // Update cache
        final updated = {...lastIds, ...notices};
        await prefs.setString(cacheKey, updated.join(','));
      }
    }
    
    debugPrint('Check complete. Total new notices: $totalNewNotices');
  }

  /// Simulate alerts for testing - manually check for new notices and show notifications
  Future<void> simulateAlerts() async {
    final prefs     = await SharedPreferences.getInstance();
    final raw       = prefs.getStringList(_kSaved) ?? [];
    final keywords  = raw
        .map((s) {
          try {
            return SavedKeyword.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<SavedKeyword>()
        .toList();

    final wbService  = WorldBankService();
    final tedService = TEDService();

    int totalAlerts = 0;

    for (final kw in keywords) {
      if (!kw.alertEnabled) continue;

      final cacheKey = '$_kCache${kw.keyword}';
      final lastIds  = (prefs.getString(cacheKey) ?? '').split(',').toSet();

      final notices = <String>[];
      String firstTitle = '';

      try {
        if (kw.sources.contains('World Bank')) {
          final r = await wbService.search(keyword: kw.keyword, rows: 10);
          for (final n in r) {
            if (!lastIds.contains(n.id)) {
              notices.add(n.id);
              if (firstTitle.isEmpty) firstTitle = n.title;
            }
          }
        }
        if (kw.sources.contains('TED Europa')) {
          final r = await tedService.search(keyword: kw.keyword, rows: 10);
          for (final n in r) {
            if (!lastIds.contains(n.id)) {
              notices.add(n.id);
              if (firstTitle.isEmpty) firstTitle = n.title;
            }
          }
        }
      } catch (e) {
        debugPrint('Error checking alerts for ${kw.keyword}: $e');
      }

      if (notices.isNotEmpty) {
        await _plugin.show(
          kw.keyword.hashCode,
          '${notices.length} new notice${notices.length > 1 ? 's' : ''} — ${kw.keyword}',
          firstTitle,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId, _channelName,
              importance: Importance.high,
              priority:   Priority.high,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              sound: 'default',
            ),
          ),
        );
        // Update cache
        final updated = {...lastIds, ...notices};
        await prefs.setString(cacheKey, updated.join(','));
        totalAlerts++;
      }
    }

    // Show summary notification if no specific alerts were triggered
    if (totalAlerts == 0 && keywords.isNotEmpty) {
      final enabledCount = keywords.where((k) => k.alertEnabled).length;
      await _plugin.show(
        'test_alerts'.hashCode,
        'Alert Test Complete',
        'Checked $keywords.length keywords ($enabledCount with alerts enabled). No new notices found.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId, _channelName,
            importance: Importance.low,
            priority:   Priority.low,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'default',
          ),
        ),
      );
    }
  }
}
