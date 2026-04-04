// lib/main.dart

import 'package:flutter/material.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise shared preferences storage
  await StorageService.getInstance();

  // Initialise notifications + background fetch
  final notifications = NotificationService();
  await notifications.init();
  await notifications.requestPermissions();

  runApp(BidAtlasApp(notifications: notifications));
}

class BidAtlasApp extends StatefulWidget {
  final NotificationService notifications;
  
  const BidAtlasApp({super.key, required this.notifications});

  @override
  State<BidAtlasApp> createState() => _BidAtlasAppState();
}

class _BidAtlasAppState extends State<BidAtlasApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came back to foreground, check for new notices
      widget.notifications.checkForNewNotices();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:                      'Bid Atlas',
      debugShowCheckedModeBanner: false,
      theme:                      AppTheme.light,
      home:                       const MainNavigationScreen(),
    );
  }
}
