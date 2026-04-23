# ai_agent_app

A cross-platform Flutter application (Android, iOS, Web) for an AI chat agent.

## Project structure

```
lib/
  main.dart           # App entry point
  screens/            # Full-screen widgets (ChatScreen)
  widgets/            # Reusable UI components (MessageBubble)
  services/           # Business logic / API clients (AgentService)
  models/             # Data models (Message)
android/              # Android platform project
ios/                  # iOS platform project
web/                  # Web platform project
test/                 # Widget & unit tests
```

## Requirements

- Flutter SDK 3.32+ (Dart 3.8+)
- For Android builds: Android Studio + Android SDK
- For iOS builds: macOS with Xcode

## Run locally

```bash
flutter pub get
flutter run                 # auto-detect connected device
flutter run -d chrome       # web
flutter run -d android      # android emulator/device
flutter run -d ios          # ios simulator/device
```

## Run on Replit

This Replit is configured to build and serve the Flutter **web** version on port 5000 — the same `lib/` code runs on Android and iOS when you build it locally.

## Release builds

```bash
# Android
flutter build apk --release
flutter build appbundle --release

# iOS (run on macOS)
flutter build ios --release

# Web
flutter build web --release
```

## Tests

```bash
flutter test
```
