# Bid Atlas — Flutter App

World Bank + TED Europa procurement notices. Android + iOS.

## Setup

```bash
flutter pub get
flutter run
```

## No code generation required

Storage uses `shared_preferences` only — no Hive, no `build_runner`, no `.g.dart` files.

## Build for release

```bash
# Android
flutter build appbundle --release

# iOS
flutter build ios --release
```

## Android — add to AndroidManifest.xml

Inside `<manifest>`:
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
```

Inside `<application>`:
```xml
<service
    android:name="be.tramckrijte.workmanager.BackgroundWorker"
    android:exported="true"
    android:permission="android.permission.BIND_JOB_SERVICE" />
```

## iOS — add to Info.plist

```xml
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>processing</string>
</array>
```

## Structure

```
lib/
  main.dart
  models/
    notice.dart              # Unified WB + TED notice model
    saved_keyword.dart       # Saved keyword with alert settings
  services/
    storage_service.dart     # SharedPreferences — no Hive
    world_bank_service.dart  # World Bank API
    ted_service.dart         # TED Europa API + RSS fallback
    notification_service.dart
  screens/
    home_screen.dart
    saved_screen.dart
  widgets/
    notice_card.dart
  theme/
    app_theme.dart
```

## Credits

Built by Aqib Ahmed, KPMG G&PS
Personal initiative — not an official KPMG tool.
