# ChatNova

ChatNova is an Android-first messaging and social app with a companion Next.js web workspace. Its visual direction follows the supplied ChatNova reference: blue/purple identity, rounded surfaces, clean typography and five primary tabs.

## Repository layout
- `apps/mobile/` — Flutter client and Android platform scaffold
- `apps/web/` — Next.js web landing surface, moderation console and server APIs
- `packages/shared-types/` — shared TypeScript contracts
- `firebase/` — Firestore rules and composite indexes
- `.github/workflows/` — manual Flutter quality workflow

## Feature implementation map
- **Phase 1 — Foundation:** Flutter app, branding, light/dark themes, auth UI/service layer, email verification, username reservation and profile screens.
- **Phase 2 — Messaging:** Firestore direct chats, group creation, live conversation stream, message send/edit/delete repositories, read receipt/typing primitives and attachment upload/download services.
- **Phase 3 — Social:** text stories, community and channel create/follow, public username search, privacy settings, block/report primitives and moderation queue API.
- **Phase 4 — Advanced:** WebRTC peer client, Firestore call signaling, call screen, incoming call list, call history query, per-user pin/archive preferences and device registration.
- **Phase 5 — Admin/release:** Next.js admin moderation surface, protected report APIs, authenticated B2 presigned upload/download routes, security rules, indexes and Android platform scaffold.

## Configure before running
Read [Mobile setup](apps/mobile/README.md) and [Web setup](apps/web/README.md). Firebase project files, OAuth configuration, B2 credentials, admin allow-list and deployment URLs are environment-specific and must be supplied by the project owner.

## Important current limitations
- Firebase Auth setup, Google OAuth client configuration and project-specific credentials must still be supplied by the owner.
- GitHub Actions runs Flutter formatting, analysis, unit tests and an Android debug build on relevant pushes. Web CI runs TypeScript checks and a Next.js production build. These checks do not replace Firebase Emulator rules tests, live backend integration tests or physical-device testing.
- Reliable WebRTC calling requires a secured TURN relay; STUN-only calling will not work on every carrier/NAT.
- Group management, rich media types, channels, disappearing messages, moderation operations and account deletion need additional end-to-end hardening before public release.
- The local demo account (`unknown@gmail.com` / `freeaccount`) is a debug-only UI preview and does not create a Firebase account or send real messages.
- Uploaded media is delivered through short-lived signed download URLs; do not configure a public bucket for private user attachments.
- No in-app media library is included.
- Do not describe this repository as production-ready until Firebase/B2 setup, security review, analyzer/build checks and real-device tests pass.

## Free-tier policy
Use free/open-source tooling where possible. Firebase, Vercel and storage free quotas are limited and can change; they are not unlimited. Vercel Hobby has usage and eligibility restrictions. No paid domain is required for a `.vercel.app` deployment. Never commit secrets.
