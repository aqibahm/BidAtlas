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
    if (taskName != _taskName) return true;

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

    final plugin = FlutterLocalNotificationsPlugin();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios     = DarwinInitializationSettings();
    await plugin.initialize(const InitializationSettings(android: android, iOS: ios));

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
        await plugin.show(
          kw.keyword.hashCode,
          '${notices.length} new notice${notices.length > 1 ? 's' : ''} — ${kw.keyword}',
          firstTitle,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId, _channelName,
              importance: Importance.high,
              priority:   Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
        // Update cache
        final updated = {...lastIds, ...notices};
        await prefs.setString(cacheKey, updated.join(','));
      }
    }

    return true;
  });
}

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios     = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
    await Workmanager().registerPeriodicTask(
      _taskName, _taskName,
      frequency:   const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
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
            iOS: DarwinNotificationDetails(),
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
        'Checked ${keywords.length} keywords (${enabledCount} with alerts enabled). No new notices found.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId, _channelName,
            importance: Importance.low,
            priority:   Priority.low,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }
}
