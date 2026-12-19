import 'server-only';
import { cert, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

function app() {
  if (getApps().length) return getApps()[0]!;
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const privateKey = process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n');
  if (!projectId || !clientEmail || !privateKey) throw new Error('Firebase Admin is not configured.');
  return initializeApp({ credential: cert({ projectId, clientEmail, privateKey }) });
}
export const adminAuth = () => getAuth(app());
export const adminDb = () => getFirestore(app());
export async function verifyBearer(request: Request) {
  const header = request.headers.get('authorization') ?? '';
  if (!header.startsWith('Bearer ')) throw new Error('UNAUTHENTICATED');
  return adminAuth().verifyIdToken(header.slice(7), true);
}
