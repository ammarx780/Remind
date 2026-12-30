# ReMind

ReMind is a Flutter app for tracking mood, keeping a journal and practicing short wellness exercises. The home screen brings daily check-ins, activities and progress together.

## Features

- Record a mood, write a journal entry or keep a gratitude log.
- Follow guided breathing and grounding exercises with ambient audio.
- Draw and save doodles, play puzzles and review progress charts.
- Set reminders and use guest mode or Firebase sign-in.
- Configure optional chat and resilience activities.

## Technology and layout

The app uses Flutter and Dart, Firebase Authentication, Google Sign-In and Firebase Realtime Database. SharedPreferences and Flutter Secure Storage handle local state. Charts use fl_chart, audio uses audioplayers and reminders use flutter_local_notifications.

| Path | Contents |
| --- | --- |
| `lib/main.dart` | Startup and app theme |
| `lib/` | Screens, navigation and journal |
| `lib/core/` | Models, configuration, themes, utilities and storage services |
| `lib/activities/` | Exercises, games and drawing tools |
| `lib/services/` | Audio, notifications, analytics and AI integrations |
| `assets/` | Logo, screen headers and audio |
| `android/`, `ios/`, `web/` | Mobile and web platform projects |
| `linux/`, `macos/`, `windows/` | Desktop project scaffolding |
| `offline_demo/source/` | Separate guest preview with browser storage |
| `test/` | Flutter test scaffold |

## Run the mobile app

Use Flutter with Dart 3.7 or a compatible later 3.x release, a configured Android or iOS development environment, the Firebase CLI and FlutterFire CLI.

1. From the project root, run `flutter doctor` and `flutter pub get`.
2. Create a Firebase project with Realtime Database. Enable email/password and Google authentication. Restrict database access to authorized users and register your Android signing fingerprints for Google Sign-In.
3. Run `firebase login` and `flutterfire configure`. Select the project and target platforms. Verify that `lib/firebase_options.dart` and the appropriate client files (`android/app/google-services.json` or `ios/Runner/GoogleService-Info.plist`) are present. For iOS, register the reversed Google client ID as a URL scheme in Xcode.
4. Copy `dart_defines.example.json` to `dart_defines.json`. Set `FIREBASE_DATABASE_URL` to the full database endpoint. Set `GOOGLE_CLIENT_ID` and `GOOGLE_SERVER_CLIENT_ID` to the platform and web OAuth client IDs for Google Sign-In.
5. Start an emulator or connect a device, then run `flutter run --dart-define-from-file=dart_defines.json`.

Keep local configuration out of Git. AI settings are optional for the core screens. Build-time values can be recovered from client binaries. Keep production provider credentials on a backend and route requests through it before distributing the app.

## Offline guest preview

From `offline_demo/source/`, run `flutter pub get` followed by `flutter run -d chrome`. The preview uses local browser storage for journal entries. Use sample data and the same browser profile and origin when checking persistence. This version omits live authentication, AI and notification services.

## Project team

CS4193 · Mobile Application Development · Assignment 3  
Muhammad Ammar, Shoaib Pervaiz and Waqas Ahmed
