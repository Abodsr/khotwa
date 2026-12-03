# Khotwa (خطوة) - Patient App Prototype

Interactive Flutter prototype. No backend. All data is mock, in memory.

## Run
1. Install Flutter (3.22 or newer).
2. In this folder, generate the platform folders once:
   `flutter create . --project-name khotwa --org com.khotwa`
   (keeps `lib/` and `pubspec.yaml` as they are)
3. `flutter pub get`
4. `flutter run` (phone or emulator)

For web: `flutter run -d chrome`. Needs internet on first launch for Google Fonts (Inter, Cairo).

## Demo path
Splash -> onboarding -> demo login (pre-filled) -> code `KH-4092` -> Send Connection Request -> "Simulate Doctor Approval".
Then Home -> Start Session (center camera button) -> use the demo bar (+1 Correct Rep, Form Warning, Low Confidence, Report Pain).
Reach 10 reps -> Exercise Completed -> Finish Level 2 -> "Submitted for Dr. Tarek's Approval".
Profile -> Reset Demo to start over. EN / عربي toggle is on most screens and in Profile.

## Files (lib/)
theme.dart, mock_data.dart (data + AppState), main.dart, auth_screens.dart, home_screen.dart (shell + home),
plan_screens.dart, ai_session_screen.dart, progress_profile_screens.dart

## Status
Written without a Flutter SDK available, so it was NOT compiled or run. Expect to fix small compile issues on first run.
