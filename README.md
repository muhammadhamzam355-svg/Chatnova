# ChatNova

A modern messaging application focused on a clean, reliable, and privacy-conscious communication experience.

## Repository structure
- `apps/mobile/` — Flutter Android-first application
- `firebase/` — Firestore security rules and indexes
- `.github/workflows/` — automated Flutter quality checks

## Phase 1 implementation
- Flutter app foundation with Material 3 and responsive layouts
- Original ChatNova vector brand mark
- Light/dark theme support
- Firebase Email/Password authentication
- Google Sign-In integration
- Email verification and password reset
- Mandatory unique @username reservation
- Editable display name and bio
- Firestore security rules and GitHub Actions CI workflow

## Setup
Follow [apps/mobile/README.md](apps/mobile/README.md) to configure Firebase and run the Android app.

## Important
Firebase project configuration, Android signing fingerprints, and OAuth setup are environment-specific and are not stored in this repository. A successful GitHub commit does not mean the Android build or Firebase authentication has been device-tested. Check the Actions run for analyzer and test results.

## Free-tier principles
- Prefer free/open-source tooling and services.
- Do not introduce paid APIs, hosting, or domain dependencies without approval.
- Free-tier quotas and provider policies can change; they are not unlimited.
- Never commit API keys, tokens, passwords, or service-account credentials.
