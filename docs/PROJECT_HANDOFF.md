# ChatNova — Complete Project & AI Handoff Guide

> **Purpose:** This document is the handoff manual for a developer or another AI assistant taking over ChatNova. Read it before changing code. It explains the app, website, service architecture, API connections, setup, deployment, security boundaries and unfinished work.
>
> **Important:** Code existing in the repository does not mean the owner's cloud services or credentials are configured, nor does it mean a feature has passed real-device integration tests. Always distinguish implemented, configured, tested and production-ready.

## 1. Product overview

ChatNova is an Android-first messaging and social application with a companion web workspace.

- **Mobile:** Flutter / Dart Android app.
- **Website and backend APIs:** Next.js 14, React and TypeScript.
- **Authentication and real-time database:** Firebase Authentication and Cloud Firestore.
- **Push notifications:** Firebase Cloud Messaging, dispatched by protected Next.js APIs using Firebase Admin.
- **Media storage:** Backblaze B2 using its S3-compatible API. The server signs short-lived upload/download URLs; mobile transfers files directly to B2.
- **Voice/video:** Flutter WebRTC for media, Firestore for signaling. Production reliability requires a TURN relay and short-lived TURN credentials.
- **Hosting target:** Vercel for the web app; GitHub Actions for Android CI and release artifacts.
- **Shared contracts:** TypeScript interfaces in packages/shared-types. This is not currently a generated Dart SDK.

The mobile app's five main areas are Chats, Updates, Communities, Calls and Profile. The website currently provides a public landing page, moderation console and API endpoints; it is not yet a complete browser-based messaging client.

## 2. Repository structure

~~~text
/
├── README.md
├── docs/
│   └── PROJECT_HANDOFF.md
├── apps/
│   ├── mobile/                 # Flutter Android client
│   │   ├── lib/main.dart       # Firebase bootstrap and app entry
│   │   └── lib/src/features/   # Auth, messaging, social, calls, profile, notifications
│   └── web/                    # Next.js website and server APIs
│       ├── src/app/            # Pages and API route handlers
│       ├── src/lib/            # Firebase Admin and B2 server helpers
│       └── .env.example        # Server environment variable names
├── packages/shared-types/      # TypeScript data contracts
├── firebase/
│   ├── firestore.rules
│   └── firestore.indexes.json
├── firebase.json
└── .github/workflows/
    ├── flutter-ci.yml
    ├── web-ci.yml
    └── android-release.yml
~~~

### Mobile code map

| Area | Main source locations |
|---|---|
| Startup, routing, themes | apps/mobile/lib/main.dart, lib/src/app.dart, lib/src/theme/ |
| Authentication | lib/src/features/auth/ |
| Profile and privacy | lib/src/features/profile/ |
| Direct and group chats | lib/src/features/messaging/chat_repository.dart, group_repository.dart |
| Messages and conversation UI | lib/src/features/messaging/chat_message.dart, conversation_screen.dart |
| Media transfer | lib/src/features/messaging/media_upload_service.dart, media_download_service.dart |
| Stories and communities | lib/src/features/social/ |
| Calls | lib/src/features/calls/call_signaling_repository.dart, webrtc_call_client.dart, call_session_controller.dart |
| Push notifications | lib/src/features/notifications/ |

### Web code map

| Area | Main source locations |
|---|---|
| Public landing page | apps/web/src/app/page.tsx |
| Admin moderation UI | apps/web/src/app/admin/page.tsx |
| Firebase Admin SDK | apps/web/src/lib/firebase-admin.ts |
| B2 storage client/config | apps/web/src/lib/storage.ts |
| Upload URL API | apps/web/src/app/api/media/presign/route.ts |
| Download URL API | apps/web/src/app/api/media/download/route.ts |
| Message notification API | apps/web/src/app/api/notifications/message/route.ts |
| Call notification API | apps/web/src/app/api/notifications/call/route.ts |
| Moderation API | apps/web/src/app/api/admin/reports/route.ts |
| Health endpoint | apps/web/src/app/api/health/route.ts |

## 3. How the mobile app works

### 3.1 Startup

1. Android launches Flutter at apps/mobile/lib/main.dart.
2. The app calls Firebase.initializeApp().
3. If CHATNOVA_ENABLE_APP_CHECK=true is supplied at build time, it attempts Firebase App Check using Android Play Integrity.
4. After successful Firebase bootstrap, it starts ChatNovaApp inside Riverpod ProviderScope.
5. lib/src/app.dart configures GoRouter, light/dark themes and the authentication gate.
6. If Firebase bootstrap fails, debug builds show a local demo preview; non-debug builds show a Firebase setup screen.

**Demo mode is not a backend.** The debug-only preview credentials in demo_mode.dart only open sample local UI. They do not create a Firebase account, send a real message, upload a file or connect to cloud services.

### 3.2 Authentication and account setup

The intended real flow is:

1. User signs up with Firebase email/password or Google sign-in.
2. Firebase Authentication manages the identity and issues an ID token.
3. Email verification is required by protected flows.
4. The user chooses a unique username. Username reservation and profile records are stored in Firestore.
5. The authenticated user enters the main app.
6. On sign-out, the Firebase session closes; Google sign-out is also requested by the auth service.

Google sign-in requires correct Android package registration, SHA fingerprints, OAuth client configuration and provider enablement in the Firebase/Google Cloud project. These values must come from the project owner; never invent them.

### 3.3 Messaging flow

The current Flutter client talks directly to Firestore for live chat data.

1. The signed-in user finds another public profile.
2. ChatRepository.openDirectConversation() creates or reuses a stable conversation ID based on the two sorted user IDs.
3. The conversation document stores member IDs, creator, type and last-message metadata.
4. The chat list listens to conversations where the current UID is a member.
5. The conversation screen listens to its messages subcollection in chronological order.
6. Sending text writes a message document and updates conversation metadata in a Firestore batch.
7. Read receipts and message edit/delete operations update the message document.
8. If CHATNOVA_API_BASE_URL was supplied at build time, the client calls the notification API after saving the message. Notification failure does not undo the Firestore message write.

Firestore is the source of truth for chat messages. The Next.js API is not a general chat proxy.

### 3.4 Social features

Stories, communities, channels, reports, privacy preferences, blocked-user records and per-user chat preferences use Firestore repositories/documents. Before changing a collection or field, inspect its repository and the matching Firestore rule.

A repository method or screen does not prove that every user journey, edge case, moderation workflow or backend automation is complete. Test the full flow.

### 3.5 Media upload and download

The mobile app must never receive B2 secret credentials. The intended flow is:

1. User selects a file using the mobile picker/camera.
2. Mobile obtains the current Firebase ID token.
3. Mobile sends file name, MIME type and byte size to POST /api/media/presign with Authorization: Bearer <Firebase ID token>.
4. The web server verifies the token and verified-email status.
5. The server validates declared MIME type and size (currently up to 100 MB), creates a random key under users/<uid>/uploads/..., and signs a B2 S3-compatible PUT URL valid for five minutes.
6. Mobile uploads the bytes directly to B2 using that signed URL.
7. The storage key is saved with the message. The storage key, not a permanent public URL, is the durable reference.
8. To download, mobile calls GET /api/media/download?conversationId=...&messageId=... with its Firebase ID token.
9. The server checks conversation membership, reads the message storage key and returns a short-lived signed GET URL (currently two minutes).
10. Mobile downloads from B2 using that URL.

**Security:** Keep the bucket private for user attachments. Never expose B2 application keys in Flutter, browser JavaScript, Git or public logs. Configure B2 CORS for only real app origins and required signed PUT headers. The upload route currently validates client-declared size before signing; production hardening must verify actual uploaded object size using a trusted server-side process. Client-declared size is not proof of actual size.

### 3.6 Push notifications

1. Mobile requests notification permission and obtains an FCM registration token.
2. The token is stored under users/<uid>/devices/<token> in Firestore.
3. After a message is saved, the sender's client calls POST /api/notifications/message.
4. After a call offer is created, the caller's client calls POST /api/notifications/call.
5. The web API verifies the Firebase ID token and checks sender/conversation or call ownership before sending through Firebase Admin Messaging.
6. Target devices receive the FCM notification.

Firebase Admin credentials remain server-side. Add token-refresh handling and stale-token cleanup before production.

### 3.7 Voice and video calling

There are two separate systems:

- **Signaling:** Firestore stores call metadata, offer/answer session descriptions, ICE candidates and call status.
- **Media transport:** WebRTC obtains microphone/camera media and negotiates the peer-to-peer connection.

The current WebRTC client has a basic public STUN fallback. STUN alone cannot guarantee calls across carrier-grade NAT, restrictive Wi-Fi or firewalls. Production calling needs a reliable TURN service, server-issued short-lived TURN credentials, network/device testing, lifecycle handling and abuse/rate controls. Never hard-code long-lived TURN secrets in the app.

### 3.8 TURN relay with Coturn (voice/video reliability)

Coturn is the recommended self-hosted TURN/STUN server for ChatNova. Coturn is free and open-source software; running it still requires a reachable server, public network bandwidth and operational maintenance. A VPS, cloud bandwidth or a static public IP may cost money. Do not describe the hosted service as automatically free or unlimited.

**Current implementation status (must remain explicit):**
- `WebRtcCallClient` accepts an optional `iceServers` list.
- If no list is injected, it currently uses only the public Google STUN server.
- Firestore signaling stores offers, answers and ICE candidates.
- There is not yet a production Coturn deployment, TURN-credential issuing API, or app-side secure credential-fetch flow. Adding Coturn documentation does not mean TURN is configured or calls are production-ready.

**Recommended call connection strategy:**
1. The app obtains short-lived ICE server configuration from an authenticated HTTPS backend endpoint.
2. The backend authenticates the Firebase ID token and returns TURN URLs plus temporary username/credential values.
3. The app passes those values into `WebRtcCallClient(iceServers: ...)` before `initialize()`.
4. WebRTC tries direct connectivity where possible (STUN/host/srflx candidates) and uses TURN relay when direct paths fail.
5. Keep signaling in Firestore; Coturn relays media packets only when selected by ICE. Coturn is not a replacement for Firebase signaling.

**Coturn deployment checklist:**
- Provision a maintained Linux server with a stable public IP or DNS name.
- Install Coturn from the operating system's trusted package repository, or deploy a pinned, maintained container image.
- Configure a dedicated TURN hostname, for example `turn.example.com`, with valid TLS certificates if using TURN over TLS.
- Configure the external/public IP mapping correctly when the server is behind NAT.
- Configure a bounded UDP relay port range and allow the required listener and relay ports in both the host firewall and cloud firewall/security group.
- Support UDP and TCP listeners; offer TURN/TLS (commonly on TCP 5349) for networks that block ordinary UDP. Confirm the exact ports chosen in the deployment configuration.
- Use authenticated TURN with a shared secret and time-limited REST credentials. Do not enable anonymous/open relay access and do not expose the shared secret to the mobile app.
- Restrict management access, apply OS/security updates, monitor allocation count, bandwidth and errors, and configure log rotation.
- Test from separate real devices on Wi-Fi and cellular networks, including restrictive NAT/firewall conditions.

**Credential security model:**
- Store the Coturn shared secret only in the backend deployment secret store (for example, a server environment variable such as `TURN_SHARED_SECRET`). Never commit it or place it in Flutter `--dart-define`, app assets, Firestore documents or client-visible configuration.
- Add an authenticated backend route (for example, `GET /api/calls/ice-servers`) that verifies the Firebase ID token and issues Coturn's time-limited REST username and HMAC credential. The exact username expiry format and HMAC algorithm must match the deployed Coturn `use-auth-secret` configuration.
- Return only ICE server URLs, temporary username and temporary credential to the requesting signed-in client. Use a short expiry appropriate for call setup and refresh credentials for later calls; never return the shared secret.
- Apply per-user/IP rate limits and avoid logging credentials or full authorization headers.
- The client must fetch configuration before creating the peer connection and inject it into `WebRtcCallClient`. Handle endpoint failure safely and report that TURN is unavailable; do not silently claim relay coverage.

**Example configuration shape (placeholders only):**

~~~yaml
# Illustrative coturn configuration; validate directives against the installed version.
listening-port=3478
tls-listening-port=5349
fingerprint
use-auth-secret
static-auth-secret=REPLACE_WITH_A_LONG_RANDOM_SERVER_SECRET
realm=turn.example.com
external-ip=YOUR_PUBLIC_IP
min-port=49160
max-port=49200
no-cli
no-multicast-peers
no-loopback-peers
# Configure certificate-file and pkey-file for TURN/TLS.
# Configure logging and relay-ip according to the host/network topology.
~~~

Do not copy the placeholder secret or public IP literally. Keep the relay port range aligned with firewall rules and the server's capacity. Review Coturn's current configuration documentation for version-specific options before deployment.

**Acceptance tests before production:**
- TURN credentials are unavailable without a valid Firebase ID token.
- Expired credentials stop authorizing new TURN allocations.
- No client bundle, APK, source map, log or Firestore record contains the shared secret.
- A test call succeeds with relay candidates when direct peer connectivity is deliberately unavailable in a controlled test network.
- Audio, video, mute, camera switching, call end/reconnect and background/foreground transitions are tested on multiple Android devices and networks.
- Monitor relay bandwidth and cost; video relay can consume substantial outbound traffic.

### 3.9 Zero-budget calling plan (no paid hosting)

**Owner constraint:** ChatNova must support development and initial testing without buying a VPS, TURN hosting, a domain, paid API access or other paid infrastructure. Do not assume the owner can pay for hosting or bandwidth. The initial call architecture must therefore avoid requiring a self-hosted Coturn server.

**Chosen initial architecture:**
- **1-to-1 audio and video media:** WebRTC peer-to-peer (P2P).
- **ICE discovery:** public STUN only, using the existing STUN fallback in `WebRtcCallClient`.
- **Call signaling:** existing Firestore call documents, offers/answers and ICE candidate subcollections.
- **Incoming-call notification:** existing FCM / Next.js call notification flow, where configured.
- **No TURN relay in the initial zero-budget release.** Do not add a paid TURN provider or create a billable resource without the owner's explicit approval.

**How it works:**
1. Caller creates the call record in Firestore and publishes an offer.
2. Callee receives the call state/notification and publishes an answer.
3. Both clients exchange ICE candidates through Firestore.
4. WebRTC attempts to establish a direct connection between the two devices. Audio/video then flows peer-to-peer rather than through the Next.js website or Firestore.
5. Firestore is used for signaling and call state only; it does not carry the audio/video stream.

**Important limitations:**
- STUN-only P2P is not reliable on every carrier network, restrictive Wi-Fi, symmetric NAT or firewall. Some users may be unable to connect until a TURN relay is available.
- Do not promise 100% call connectivity, guaranteed call quality or universal network compatibility with STUN-only calling.
- Direct P2P can expose network-address information to the other call participant as part of connectivity. Review the privacy implications and explain them in the product's privacy information before public launch.
- Firebase free quotas and policies can change and are not unlimited. Monitor Firestore reads/writes, FCM usage and any deployed web hosting limits. Do not describe the entire service as unlimited free hosting.
- Group calls are out of scope for this initial 1-to-1 P2P plan; a scalable group-call architecture generally needs an SFU or equivalent media infrastructure.

**Implementation requirements:**
- Keep the current injectable `iceServers` support in `WebRtcCallClient` so a TURN service can be added later without redesigning call signaling.
- Keep the STUN fallback configurable and avoid hard-coding secrets (public STUN URLs are not credentials).
- Ensure offer/answer and ICE candidate listeners are cleaned up on accept, reject, hang-up, timeout and sign-out.
- Handle ICE connection state changes, permission denial, camera/microphone unavailable, network changes, call timeout and reconnect UI.
- Test two physical Android devices, first on the same Wi-Fi and then on separate Wi-Fi/mobile networks. Record success/failure by network type; a successful same-Wi-Fi test alone is insufficient.
- Test audio-only and video calls, mute/unmute, camera enable/disable, camera switch, speaker route, app background/foreground, reject, busy, missed call and hang-up.
- Do not treat emulator-only tests as proof of real-network connectivity.

**Upgrade path if funding becomes available:** deploy Coturn or select a suitable managed TURN service, issue short-lived credentials from an authenticated backend endpoint, inject those ICE servers into the existing WebRTC client, and test relay connectivity. Section 3.8 describes the Coturn option. Any hosted TURN service, bandwidth, quota or overage must be reviewed for cost before enabling it.

**Implementation update (2026-12-19):** The zero-budget calling upgrade is being implemented on a feature branch. The current code changes include:
- `WebRtcCallClient`: remote ICE candidates received before the remote SDP are queued and flushed after the session description is applied; ICE state and remote-stream callbacks are exposed; microphone/camera toggles, speaker routing, camera switching and media-track cleanup are supported.
- `CallSessionController`: caller and callee observe call status, the caller applies the answer once, remote terminal states clean up the session, unanswered outgoing calls expire as missed after 45 seconds, and temporary ICE disconnections receive a 12-second recovery grace period before being marked failed.
- `CallScreen`: connection/ringing/reconnecting status, speaker/earpiece control, camera flip, mute and camera controls, remote hang-up feedback, and camera pause/resume when the app backgrounds.
- Android library `compileSdk` is now configured through the Android Components DSL finalization hook rather than `afterEvaluate`, which was too late for Firebase/Flutter plugin configuration.

**Verification status:** These are source changes only at this stage. They have not yet passed Flutter format/analyzer/tests/APK CI, and no two-device or separate-network call test has been completed. STUN-only connectivity remains best-effort; there is no automatic guarantee or TURN fallback. Do not mark calling release-ready until the feature branch CI passes and real Android device tests cover same-Wi-Fi and cross-network calls.

## 4. How the website works

The web workspace is a Next.js application in apps/web.

- / is the public ChatNova landing page.
- /admin is a moderation console for trusted operators.
- /api/health returns a basic service health response.
- /api/media/* provides server-authorized signed media transfer URLs.
- /api/notifications/* dispatches FCM notifications after authorization.
- /api/admin/reports lets authorized admins read and update report status.

The website is not currently a complete browser messaging client. Do not describe it as one unless a real web chat client is implemented and tested.

### Admin access

The moderation API verifies a Firebase ID token and requires either the Firebase custom claim admin=true or a UID in ADMIN_UIDS. The current admin page has a trusted-operator token-entry UI. Before public launch, replace this with a secure admin sign-in/session experience. Never log or share admin tokens.

## 5. API reference

Protected API calls use HTTPS in deployed environments and a Firebase ID token:

~~~http
Authorization: Bearer <Firebase-ID-token>
~~~

| Method and path | Purpose | Authorization |
|---|---|---|
| GET /api/health | Basic service health response | Public |
| POST /api/media/presign | Create a short-lived B2 upload URL | Verified Firebase user |
| GET /api/media/download?conversationId=...&messageId=... | Create a short-lived B2 download URL | Verified conversation member |
| POST /api/notifications/message | Notify other members about a saved message | Verified sender and conversation member |
| POST /api/notifications/call | Notify recipient about a ringing call | Verified caller and call owner |
| GET /api/admin/reports?status=open | List reports by status | Admin claim or UID allow-list |
| PATCH /api/admin/reports | Update report status and note | Admin claim or UID allow-list |

### Upload request example

~~~json
{
  "fileName": "photo.jpg",
  "contentType": "image/jpeg",
  "size": 245760
}
~~~

The successful response contains uploadUrl, key and expiresIn. The client then PUTs the selected bytes to the returned URL using the required signed headers. Never construct a signed URL yourself.

### Notification request examples

~~~json
{ "conversationId": "conversation-id", "messageId": "message-id" }
~~~

~~~json
{ "callId": "call-id" }
~~~

These endpoints dispatch notifications; they do not replace the Firestore message/call writes. The app writes the underlying record first.

## 6. Firebase data and security

Firestore is the primary database for user profiles, conversations, messages, social content, reports, calls and per-user settings.

Authoritative configuration:
- firebase/firestore.rules
- firebase/firestore.indexes.json
- firebase.json

Rules use Firebase Authentication identity, verified-email checks, conversation membership, owner checks, admin/member checks and a default deny rule. Any schema change must be reviewed with the rules.

### Safe schema-change process

1. Find the repository method that reads/writes the collection.
2. Identify all screens and API routes using the same fields.
3. Update Firestore rules to permit only intended operations and fields.
4. Add/update composite indexes if required by queries.
5. Add tests, preferably Firebase Emulator rules tests for authorization changes.
6. Deploy to a test Firebase project first.
7. Test allowed and denied access using at least two different accounts.
8. Document migrations or compatibility behavior.

Never fix a permission error by opening the database to public reads/writes.

## 7. Environment variables and secrets

### Web server

Copy apps/web/.env.example to .env.local for local development. Configure values from the owner's Firebase service account and B2 application:

| Variable | Meaning | Sensitivity |
|---|---|---|
| FIREBASE_PROJECT_ID | Firebase project ID | Environment-specific |
| FIREBASE_CLIENT_EMAIL | Firebase Admin service account email | Sensitive configuration |
| FIREBASE_PRIVATE_KEY | Firebase Admin private key | **Secret; server only** |
| B2_ENDPOINT | B2 S3-compatible endpoint | Non-secret |
| B2_REGION | Configured B2 region | Non-secret |
| B2_BUCKET | Private bucket name | Non-secret |
| B2_KEY_ID | B2 application key ID | **Secret** |
| B2_APPLICATION_KEY | B2 application secret | **Secret** |
| B2_PUBLIC_BASE_URL | Optional base URL | Must not expose private media |
| ADMIN_UIDS | Comma-separated trusted admin UIDs | Access-control configuration |

Firebase private keys may need escaped newline handling in the deployment dashboard. The current helper converts literal backslash-n sequences into newlines.

### Mobile build-time configuration

- CHATNOVA_API_BASE_URL — deployed Next.js base URL, e.g. https://your-project.vercel.app.
- CHATNOVA_ENABLE_APP_CHECK — set true only after Android App Check / Play Integrity is registered and configured.

Example:

~~~bash
flutter build apk --release \
  --dart-define=CHATNOVA_API_BASE_URL=https://your-project.vercel.app \
  --dart-define=CHATNOVA_ENABLE_APP_CHECK=true
~~~

The Android Firebase config file apps/mobile/android/app/google-services.json must match package ID com.chatnova.app. It is supplied by the owner. The release workflow expects the GitHub secret GOOGLE_SERVICES_JSON_BASE64.

### TURN server configuration (backend only)

When Coturn is deployed, add its secret to the web server's environment configuration (for example, `TURN_SHARED_SECRET`) and keep the TURN hostname/URLs in server configuration. These are not present in the current `.env.example` because the credential endpoint and deployment are not implemented yet. Update `apps/web/.env.example` only when the endpoint is added, documenting which values are public configuration and which are secrets.

The mobile app must receive only short-lived TURN credentials from the authenticated backend endpoint. Never add `TURN_SHARED_SECRET` to mobile build arguments, Dart constants or a checked-in file.

### Secret handling rules

- Never ask the user to paste private keys into chat or commit them to the repository.
- Use deployment environment settings and GitHub Actions secrets.
- Rotate credentials accidentally committed or exposed; deleting them from the latest commit is not sufficient.
- Use separate Firebase/B2 projects and credentials for development and production.
- Keep Firebase Admin and B2 code server-only. Never import secrets into client components.

## 8. Local development

### Flutter / Android

Requirements: Flutter stable, compatible Dart SDK, Java 17 or the Java version required by the pinned Android Gradle Plugin, and Android SDK packages matching Gradle configuration.

~~~bash
cd apps/mobile
flutter doctor -v
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test --reporter expanded
flutter build apk --debug
~~~

For real Firebase testing, configure the Android app, enable Email/Password and Google providers, Firestore and Cloud Messaging, and provide generated Firebase options/config. Deploy Firestore rules and indexes before testing protected flows.

### Next.js website

Requirements: Node.js 20 (current web CI version) and npm.

~~~bash
cd apps/web
cp .env.example .env.local
# Fill .env.local using owner-provided development credentials.
npm install
npx tsc --noEmit
npm run build
npm run dev
~~~

Landing page and health route can be checked without all integrations. Media, notifications and admin APIs require their server credentials and Firebase records.

### Deploy Firestore rules/indexes

Install Firebase CLI and authenticate as a project administrator. Verify the selected project first:

~~~bash
firebase projects:list
firebase use <your-test-project-id>
firebase deploy --only firestore:rules,firestore:indexes
~~~

Use a non-production Firebase project for initial testing.

## 9. CI/CD workflows

### Flutter CI — .github/workflows/flutter-ci.yml

Runs on relevant mobile/Firebase changes pushed to main, pull requests to main, or manual dispatch. It installs Java, Gradle and Flutter stable, then runs:

1. flutter pub get
2. Dart formatting and formatting verification
3. Flutter analyzer
4. Flutter tests
5. Android debug APK build

A green run confirms only those workflow commands. It does not prove Firebase credentials, live Firestore rules, FCM, B2 uploads, WebRTC or physical-device behavior.

### Web CI — .github/workflows/web-ci.yml

Runs on relevant web changes, pull requests or manual dispatch. It installs Node 20 and npm dependencies, then runs TypeScript checking and a Next.js production build.

### Android release — .github/workflows/android-release.yml

Manually triggered. Requires an HTTPS API base URL and GitHub secret GOOGLE_SERVICES_JSON_BASE64. It creates release APK and AAB artifacts. It does not publish to Google Play.

Always inspect the latest Actions run and job logs. A pushed commit or queued workflow is not proof of success.

## 10. Known limitations and pre-release work

The following are known from the current repository documentation/code and must be rechecked before release:

- Owner-specific Firebase project, Android config, OAuth clients and production credentials still need to be supplied and verified.
- B2 bucket, CORS, private access policy, lifecycle and deployment environment need real integration tests.
- Actual uploaded object size/type should be verified server-side after upload; current presign route checks client-declared metadata.
- The initial zero-budget call plan is 1-to-1 WebRTC P2P with STUN only and no paid TURN hosting; it cannot connect on every network. See section 3.9. TURN/Coturn remains a future optional upgrade, not a prerequisite for the initial budget-constrained implementation; see section 3.8.
- FCM token refresh and invalid-token cleanup need hardening.
- Admin token-entry UI should be replaced with a secure trusted admin session before public deployment.
- Group management, richer media types, channels, disappearing-message cleanup, moderation operations and account deletion need end-to-end hardening.
- Firestore TTL cleanup is asynchronous; it is not an exact-time secure erase.
- No complete browser-based chat client is currently present.
- No in-app media library is currently included.
- Some UI decoration and call/profile details may be preview-only; inspect implementation and test actual behavior.
- Firebase Emulator rules tests, backend integration tests and physical Android-device tests are not replaced by current CI.
- Free-tier quotas are limited and can change. Free tier does not mean unlimited or guaranteed forever.

Do not mark any item complete without code changes, tests and evidence.

## 11. Recommended handoff procedure for a future developer or AI

Follow this order and keep changes reviewable.

1. **Read first:** root README, this guide, mobile README, web README, relevant source files, Firestore rules and CI workflows.
2. **Check repository state:** inspect current branch, latest commit and latest GitHub Actions runs. Do not overwrite another contributor's changes.
3. **Establish baseline:** run Flutter format/analyzer/tests/debug APK and web TypeScript/build checks. Record exact failures before editing.
4. **Resolve toolchain issues:** align Flutter, Android Gradle Plugin, Gradle wrapper/CI Gradle, Java and Android compile SDK. Android plugin subprojects may need SDK configuration too; changing only the app module may not update Flutter plugin modules.
5. **Configure Firebase test project:** Auth providers, Android app registration, SHA fingerprints, Firestore, indexes, rules, FCM and App Check. Never fabricate credentials.
6. **Configure web backend:** Vercel environment variables, Firebase Admin service account, B2 S3 endpoint/region/bucket/key and allowed CORS origins.
7. **Test APIs:** valid/expired/missing/unauthorized tokens, unverified email, non-member media download, wrong sender/call owner, invalid MIME/size, admin and non-admin access.
8. **Calling plan:** for the current zero-budget release, implement and test 1-to-1 P2P with STUN only as described in section 3.9; clearly document that some networks will fail. Only set up TURN/Coturn later if funding and explicit owner approval are available. Never expose a TURN shared secret.
9. **Test user journeys:** two real accounts on separate devices; verification, username reservation, direct/group chat, read receipts, upload/download, notifications, stories/community, block/report and calls.
10. **Security review:** Firestore rules, server authorization, object ownership, private bucket policy, secrets, rate limits, logging, abuse prevention and data retention.
11. **Update docs:** when routes, schemas, env variables, commands or deployment steps change, update this guide and the closest module README in the same change.
12. **Verify CI:** inspect job steps/logs, fix failures, rerun and report exact run URL and conclusion. Never claim a successful build without a completed green run.

### Rules for AI assistants

- Treat repository code and tests as the source of truth; this guide is a map, not a substitute for inspecting current code.
- Do not rewrite architecture or replace libraries without explaining migration impact and checking API compatibility.
- Do not add paid services, domains, hosting or APIs without explicit owner approval. Prefer the existing Firebase + Vercel + B2 design and disclose free-tier limits.
- Never invent API keys, Firebase project IDs, OAuth credentials, domains, app store credentials or production URLs.
- Never commit secrets, service-account files, private signing keys or real user data.
- Preserve existing UI and behavior unless the task asks for a change.
- Add tests for bug fixes and new business logic. For security-sensitive changes, test denied cases too.
- Keep this guide accurate: implemented, configured, tested and production-ready are different statuses.

## 12. Useful links

- Flutter app: ../apps/mobile/
- Web app: ../apps/web/
- Firestore rules: ../firebase/firestore.rules
- Firestore indexes: ../firebase/firestore.indexes.json

---

**Last reviewed:** 2026-12-19  
**Document status:** Initial engineering handoff based on repository structure and source inspected on this date. Review it after architectural, API, schema or deployment changes.


## 12. Current mobile implementation status (2026-12-19)

### Authentication and visual direction
- The intended authentication flow is email/password and Google sign-in. Phone-number and SMS OTP login are not part of the product requirement.
- Email verification and password-reset email are retained for password accounts.
- Login and account-creation screens use the ChatNova blue/violet visual system.
- The welcome flow includes a three-slide onboarding experience and remembers completion locally.
- Firebase project configuration, Google provider enablement and Android OAuth fingerprints must still be supplied by the project owner.

### Main app and preferences
- Main navigation: Chats, Updates, Communities, Calls and Profile.
- Existing Firestore-backed repositories remain the data source for conversations, stories, communities, channels and call signaling.
- A local Settings screen now exposes appearance, language selection, notification preferences, auto-download preferences and data-saver preference.
- These local preference switches currently save to SharedPreferences. They do not by themselves alter FCM delivery, media download scheduling or network transport until those features are wired to the respective services.
- Privacy preferences are stored through PrivacyRepository. Device notification registration is handled separately by DeviceRegistration.

### Android build and release
- CI builds a debug APK and architecture-split release APKs (arm64-v8a, armeabi-v7a, x86_64) with release code/resource shrinking enabled.
- CI release artifacts use the debug signing configuration solely to make test installs possible. They are not Play Store-ready production signatures. A private release keystore and protected CI secrets are required for publishing.
- APK size is only known after a successful build; compare each split APK artifact rather than the universal debug APK.
- The workflow uses the Gradle wrapper selected by the Android project, not a separately forced Gradle version.

### Remaining verification
- Run final format, analyzer, unit/widget tests, debug build and split release builds after implementation changes.
- Install and test on real Android devices: sign-up, email verification, login/reset, chat, attachment transfer, notifications, social features and calls across Wi-Fi and mobile networks.
- Confirm Firestore rules/indexes and server environment variables before enabling production data flows.
