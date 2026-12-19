# ChatNova Mobile — Phase 1

Flutter Android-first application foundation.

## Included in Phase 1
- Material 3 responsive entry, adaptive max-width auth/profile layouts, and light/dark themes.
- Original ChatNova vector brand mark.
- Firebase Email/Password registration and login.
- Email verification gate, resend verification, and password reset.
- Google Sign-In via Firebase Authentication.
- Required unique @username reservation using a Firestore transaction.
- Editable display name and bio, profile screen, sign-out.
- Firestore security rules and GitHub Actions static analysis/test workflow.

## Requirements
- Flutter stable with Dart SDK >= 3.4
- Firebase project
- Android app registered in Firebase Console
- Firebase Authentication: enable Email/Password and Google providers
- Cloud Firestore database

## Android/Firebase setup
1. From this directory, create the Android platform scaffold if it does not exist: `flutter create . --platforms android`.
2. In Firebase Console, add an Android app using the application ID configured in `android/app/build.gradle` (recommended: `com.chatnova.app`).
3. Download `google-services.json` into `android/app/`. Do not commit private service-account keys.
4. Apply the Google Services Gradle plugin using the current FlutterFire Android setup instructions for your Gradle template. Register the app's SHA-1/SHA-256 fingerprints in Firebase for Google Sign-In.
5. Enable Email/Password and Google in Firebase Authentication.
6. Ensure Google OAuth consent/configuration is completed for the Android app. For production, configure the correct package name and signing fingerprints.
7. From this directory run `flutter pub get`, then `flutter run`.
8. From repository root deploy rules/indexes with Firebase CLI: `firebase deploy --only firestore:rules,firestore:indexes`.

## Firebase rules
Rules require a verified Firebase Auth token before username reservation and profile creation. The username and user profile documents must be written in the same transaction. Usernames are immutable in this phase; account deletion and username release are intentionally not exposed.

## GitHub Actions
The workflow at `.github/workflows/flutter-ci.yml` runs dependency resolution, Dart formatting, Flutter analysis, and widget/unit tests on relevant pushes and pull requests. The workflow result must be checked on GitHub after the first run.

## Configuration and validation limits
This repository does not contain your Firebase project configuration or signing credentials. Never paste private keys into chat or commit them. Until you add your Firebase Android configuration, a real Android Firebase sign-in/build cannot be verified. CI is configured but a passing run is not assumed.
