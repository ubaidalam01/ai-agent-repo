# ai_agent_app

Cross-platform Flutter app (Android, iOS, Web) — AI chat agent.

## Stack
- Flutter 3.32 / Dart 3.8
- Packages: http, provider, cupertino_icons

## Replit setup
- Flutter SDK installed via Nix.
- Python 3.11 + Flask + openai SDK for the backend.
- Replit AI Integrations (OpenAI) is wired in — env vars `AI_INTEGRATIONS_OPENAI_BASE_URL` and `AI_INTEGRATIONS_OPENAI_API_KEY` are auto-provided.
- Workflow `Start application`: `flutter build web --release && python3 server/server.py` on port 5000.
- Deployment: autoscale, build = `flutter build web --release`, run = `python3 server/server.py`.

## Backend
- `server/server.py` — Flask app
  - `POST /api/chat` — proxies to OpenAI gpt-5 via the AI integration
  - `GET /*` — serves Flutter web assets from `build/web/`

## Project layout
- `lib/main.dart` — entry, MaterialApp
- `lib/screens/chat_screen.dart` — main chat UI
- `lib/widgets/message_bubble.dart` — chat bubble component
- `lib/services/agent_service.dart` — streaming agent client with cancellable StreamHandle
- `lib/services/chat_history_service.dart` — multi-conversation persistence via shared_preferences (key: `conversations_v2`)
- `lib/models/message.dart` — Message model (toJson/fromJson)
- `lib/models/conversation.dart` — Conversation model (id, title, messages, updatedAt)

## Chat history
- Multiple persistent conversations stored locally per device (shared_preferences).
- Drawer (hamburger menu) lists all conversations sorted by `updatedAt` desc, with rename/delete per item.
- New-chat icon in app bar (and "+" in drawer) creates a fresh conversation.
- Title auto-derived from the first user message (truncated to 40 chars).
- `android/`, `ios/`, `web/` — platform projects (auto-generated)
- `test/widget_test.dart` — basic widget tests

## Notes
- Native Android/iOS builds must be done locally (Android Studio / Xcode).
- The web preview is for development; mobile is the primary target.
