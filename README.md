# ChatNova

A modern messaging application focused on a clean, reliable, and privacy-conscious communication experience.

## Repository structure

- `apps/mobile/` — Flutter Android-first application
- `firebase/` — Firestore security rules and indexes

## Current implementation

**Phase 1 foundation source has been added**:
- Flutter app entry point and Material 3 light/dark themes
- Email/password sign-up and sign-in
- Password reset and verification email dispatch
- Unique username reservation transaction
- Starter home and profile views
- Firestore rules and a minimal widget test

## Setup requirements

See [apps/mobile/README.md](apps/mobile/README.md). A Firebase project and Android Firebase configuration are required before running the app.

## Known gaps

Google sign-in, profile editing, full responsive QA, Firebase emulator tests, App Check enforcement, and a verified Android build are not complete yet. The code is an initial Phase 1 implementation, not a release-ready build.

## Development principles

- Prefer free and open-source tools and services.
- Do not introduce paid APIs, hosting, or domain dependencies without approval.
- Never commit API keys, tokens, passwords, or other secrets.
