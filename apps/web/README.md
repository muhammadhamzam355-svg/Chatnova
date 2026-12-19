# ChatNova Web

Next.js 14 workspace with a responsive product landing page, moderation console, authenticated media-upload signing endpoint and health endpoint.

## Local setup
1. Copy `.env.example` to `.env.local`.
2. Configure Firebase Admin service account and Backblaze B2 S3-compatible credentials.
3. Run `npm install`, then `npm run dev`.
4. Deploy the web workspace on Vercel with the same environment variables.

## Security boundaries
- Firebase Admin credentials and B2 application keys are server-only.
- Upload URLs are short-lived and scoped to random per-user object keys.
- Admin APIs require a Firebase admin custom claim or UID in `ADMIN_UIDS`.
- Configure B2 CORS to allow only your deployed app origins and required PUT headers.
- Configure bucket lifecycle and object delivery policy. Private media should be delivered through an authenticated download-signing route, not a public bucket URL.
- Declared upload size is validated before signing; production deployments should verify actual object size after upload using a trusted callback/job.
- Admin page token entry is intended for trusted operators only; use a proper admin sign-in UI before public deployment.

Free-tier quotas are limited and may change. No service is guaranteed to remain free or unlimited.
