import { getMessaging } from 'firebase-admin/messaging';
import { NextResponse } from 'next/server';
import { adminAuth, adminDb, verifyBearer } from '@/lib/firebase-admin';

export const runtime = 'nodejs';

export async function POST(request: Request) {
  try {
    const token = await verifyBearer(request);
    if (token.email_verified !== true) {
      return NextResponse.json({ error: 'Verified account required' }, { status: 403 });
    }

    const body = await request.json() as { callId?: string };
    if (!body.callId) return NextResponse.json({ error: 'Missing call reference' }, { status: 400 });

    const db = adminDb();
    const call = await db.collection('calls').doc(body.callId).get();
    const data = call.data();
    if (!call.exists || data?.callerId !== token.uid || data?.status !== 'ringing') {
      return NextResponse.json({ error: 'Call not found' }, { status: 404 });
    }

    const recipient = data.recipientId as string;
    const devices = await db.collection('users').doc(recipient).collection('devices').get();
    const registrations = devices.docs.map((doc) => ({ token: doc.id, ref: doc.ref }));
    if (registrations.length === 0) return NextResponse.json({ sent: 0, failed: 0 });

    const result = await getMessaging(adminAuth().app).sendEachForMulticast({
      tokens: registrations.map((item) => item.token),
      notification: {
        title: 'Incoming ChatNova call',
        body: data.kind === 'video' ? 'Incoming video call' : 'Incoming voice call',
      },
      data: { callId: body.callId, callerId: token.uid, kind: String(data.kind ?? 'audio') },
      android: { priority: 'high', notification: { channelId: 'chat_calls', priority: 'max' } },
    });

    const staleCodes = new Set([
      'messaging/registration-token-not-registered',
      'messaging/invalid-registration-token',
    ]);
    const staleRefs = result.responses.flatMap((item, index) =>
      !item.success && item.error && staleCodes.has(item.error.code)
        ? [registrations[index]!.ref]
        : [],
    );
    if (staleRefs.length > 0) {
      const batch = db.batch();
      for (const ref of staleRefs) batch.delete(ref);
      await batch.commit();
    }

    return NextResponse.json({
      sent: result.successCount,
      failed: result.failureCount,
      staleDevicesRemoved: staleRefs.length,
    });
  } catch (error) {
    const status = error instanceof Error && error.message === 'UNAUTHENTICATED' ? 401 : 500;
    return NextResponse.json(
      { error: status === 401 ? 'Authentication required' : 'Call notification failed' },
      { status },
    );
  }
}
