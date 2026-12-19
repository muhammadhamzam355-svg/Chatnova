# ChatNova Mobile — Phase 1
Flutter source for the initial app foundation and account onboarding.

## Requirements
- Flutter stable / Dart >= 3.4
- Firebase project with Email/Password Authentication and Cloud Firestore enabled
- Android app registered in Firebase

## Setup
1. Run `flutter create . --platforms android` from this directory if the Android platform scaffold is absent.
2. Add your Firebase Android configuration at `android/app/google-services.json`.
3. Run `flutter pub get` and `flutter run`.
4. Deploy `../../firebase/firestore.rules` to your Firebase project.

## Included
Material 3 themes, welcome flow, email signup/login, password reset, verification email, username reservation and a starter home screen.

## Important limitations
Google sign-in UI/provider wiring, profile editing, full onboarding, security hardening/rate limiting, App Check, and end-to-end Firebase tests are not complete in this initial commit. Configure Firebase before running; this source has not yet been built in CI.
