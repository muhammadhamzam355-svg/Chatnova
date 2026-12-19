# ChatNova Mobile

Flutter Android-first client. Current source includes the premium five-tab UI, local conversation preview, Firebase-backed direct-chat repository, social repository primitives, call signaling data access, and device-token registration.

## Environment setup
1. Install the Flutter SDK compatible with the package constraints.
2. Configure a Firebase project for Android and generate platform options using FlutterFire CLI.
3. Enable the required Firebase products and deploy the Firestore rules.
4. Configure Google OAuth credentials and Android SHA fingerprints when enabling Google sign-in.
5. Supply storage credentials only to a trusted server-side signing endpoint; never put Backblaze B2 master keys in this app.

## Important implementation boundaries
- Conversation screen preview currently uses local in-memory sample messages; connect it to ChatRepository before treating it as live messaging.
- Call signaling repository stores signaling documents only. It is not a complete WebRTC media engine and requires a WebRTC client, permissions, and ICE/TURN infrastructure.
- Device token registration requires firebase_messaging to be included and configured in the package before use.
- Story and community repository methods require matching Firestore rules and indexes before production use.
- Firebase Auth setup and Flutter/web analyzers are intentionally deferred as requested.
- Media library / in-app file library features are intentionally excluded for now.
