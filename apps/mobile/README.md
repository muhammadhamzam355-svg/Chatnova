# ChatNova Mobile

Android-first Flutter client with a custom blue/purple interface and five primary destinations: Chats, Updates, Communities, Calls and Profile.

## Implemented client modules
- Firebase email/password and Google sign-in UI flows, email verification and unique username setup.
- Public profile search separated from private account documents.
- Firestore-backed direct conversations, group creation, live message streams, text sending, edit/delete repository methods, read receipt repository methods and typing state primitives.
- Gallery/camera/document/audio file selection with authenticated B2 presigned uploads.
- Stories, community create/join and channel create/follow flows.
- Privacy settings, block/report actions, per-user pinned/archive preferences and configurable disappearing-message TTL.
- Firebase Messaging device registration service.
- WebRTC audio/video peer client, Firestore signaling and call screen. STUN is configured as a basic default.

## Setup
1. Install Flutter stable and Android Studio / Android SDK.
2. Run `flutter create --platforms=android --project-name chatnova .` from this directory if your local Flutter installation needs the Gradle wrapper and generated Android project metadata. Preserve the ChatNova Android manifest, app Gradle file and Kotlin activity.
3. Create a Firebase project, add Android app ID `com.chatnova.app`, download `google-services.json` to `android/app/`, enable Email/Password and Google providers, Firestore and Cloud Messaging.
4. Run FlutterFire CLI configuration and use its generated Firebase options in the app bootstrap before running.
5. Register the Android app with Firebase App Check / Play Integrity before building with `--dart-define=CHATNOVA_ENABLE_APP_CHECK=true`. App Check remains opt-in until the Firebase project is configured.
6. Deploy `../../firebase/firestore.rules` and `../../firebase/firestore.indexes.json` using Firebase CLI.
7. Deploy `apps/web` to Vercel and configure its server-only environment variables from `.env.example`.
8. Pass the deployed API base URL at build time: `--dart-define=CHATNOVA_API_BASE_URL=https://YOUR-PROJECT.vercel.app`.
9. Configure Backblaze B2 bucket CORS to permit the app origin and signed PUT requests.

## Release workflow
Use GitHub Actions → Android release build. Add the Firebase Android config JSON as the repository secret `GOOGLE_SERVICES_JSON_BASE64`; provide the deployed API base URL as the workflow input. The workflow builds APK and AAB only and intentionally does not run analyzers or tests.

## Important deployment boundaries
- Firebase Auth / OAuth configuration is environment-specific and intentionally not verified in this coding pass.
- Flutter analyzer, web analyzer and real device tests were intentionally not run at the user's request.
- WebRTC currently uses STUN as a fallback. Reliable calling across restrictive mobile networks requires a properly secured TURN service and short-lived TURN credentials; signaling alone does not guarantee media connectivity.
- Upload endpoint signs a maximum declared size but actual object byte size needs server-side verification for a hardened production deployment.
- Private media downloads are authorized against conversation membership and use short-lived signed URLs.
- The current UI includes some preview-only call/profile decoration. Voice/video, direct messages and file transfer require real Firebase and B2 environment setup.
- Firestore TTL cleanup is asynchronous and may occur after the configured expiry time; do not treat it as an exact-time secure erase.
- No library / media library feature is included.
- Never put Firebase Admin credentials or B2 application keys in Flutter, the web browser, or Git.
