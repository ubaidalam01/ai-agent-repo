# ai_agent_app

Cross-platform Flutter app (Android, iOS, Web) — AI chat agent.

## Stack
- Flutter 3.32 / Dart 3.8
- Packages: http, provider, cupertino_icons

## Replit setup
- Flutter SDK installed via Nix (`flutter` system dependency).
- Python 3.11 installed to serve the built web bundle.
- Workflow `Start application` runs:
  `flutter build web --release && cd build/web && python3 -m http.server 5000 --bind 0.0.0.0`
- Port 5000 (webview) — host 0.0.0.0.

## Project layout
- `lib/main.dart` — entry, MaterialApp
- `lib/screens/chat_screen.dart` — main chat UI
- `lib/widgets/message_bubble.dart` — chat bubble component
- `lib/services/agent_service.dart` — agent reply logic (mock)
- `lib/models/message.dart` — Message model
- `android/`, `ios/`, `web/` — platform projects (auto-generated)
- `test/widget_test.dart` — basic widget tests

## Notes
- Native Android/iOS builds must be done locally (Android Studio / Xcode).
- The web preview is for development; mobile is the primary target.
