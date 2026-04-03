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

  runApp(const BidAtlasApp());
}

class BidAtlasApp extends StatelessWidget {
  const BidAtlasApp({super.key});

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
