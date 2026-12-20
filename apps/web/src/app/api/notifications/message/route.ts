import { getMessaging } from 'firebase-admin/messaging';
import type { DocumentReference } from 'firebase-admin/firestore';
import { NextResponse } from 'next/server';
import { adminAuth, adminDb, verifyBearer } from '@/lib/firebase-admin';

export const runtime = 'nodejs';

export async function POST(request: Request) {
  try {
    const token = await verifyBearer(request);
    if (token.email_verified !== true) {
      return NextResponse.json({ error: 'Verified account required' }, { status: 403 });
    }

    const body = await request.json() as { conversationId?: string; messageId?: string };
    if (!body.conversationId || !body.messageId) {
      return NextResponse.json({ error: 'Missing message reference' }, { status: 400 });
    }

    const db = adminDb();
    const conversationRef = db.collection('conversations').doc(body.conversationId);
    const conversation = await conversationRef.get();
    const members = conversation.data()?.memberIds as string[] | undefined;
    if (!conversation.exists || !members?.includes(token.uid)) {
      return NextResponse.json({ error: 'Conversation not found' }, { status: 404 });
    }

    const message = await conversationRef.collection('messages').doc(body.messageId).get();
    const data = message.data();
    if (!message.exists || data?.senderId !== token.uid || data?.deleted === true) {
      return NextResponse.json({ error: 'Message not found' }, { status: 404 });
    }

    const recipients = members.filter((uid) => uid !== token.uid);
    const deviceSnapshots = await Promise.all(
      recipients.map((uid) => db.collection('users').doc(uid).collection('devices').get()),
    );
    const registrations = deviceSnapshots.flatMap((snapshot) =>
      snapshot.docs.map((doc) => ({ token: doc.id, ref: doc.ref })),
    );
    if (registrations.length === 0) return NextResponse.json({ sent: 0, failed: 0 });

    const staleCodes = new Set([
      'messaging/registration-token-not-registered',
      'messaging/invalid-registration-token',
    ]);
    let sent = 0;
    let failed = 0;
    const staleRefs: DocumentReference[] = [];
    const messaging = getMessaging(adminAuth().app);
    // Firebase multicast accepts at most 500 registration tokens per request.
    for (let offset = 0; offset < registrations.length; offset += 500) {
      const chunk = registrations.slice(offset, offset + 500);
      const response = await messaging.sendEachForMulticast({
        tokens: chunk.map((item) => item.token),
        notification: {
          title: 'New ChatNova message',
          body: String(data.text ?? 'Attachment').slice(0, 120) || 'Attachment',
        },
        data: {
          conversationId: body.conversationId,
          messageId: body.messageId,
          senderId: token.uid,
        },
        android: { priority: 'high', notification: { channelId: 'chat_messages' } },
      });
      sent += response.successCount;
      failed += response.failureCount;
      response.responses.forEach((item, index) => {
        if (!item.success && item.error && staleCodes.has(item.error.code)) {
          staleRefs.push(chunk[index]!.ref);
        }
      });
    }
    if (staleRefs.length > 0) {
      const batch = db.batch();
      for (const ref of staleRefs) batch.delete(ref);
      await batch.commit();
    }
    return NextResponse.json({
      sent,
      failed,
      staleDevicesRemoved: staleRefs.length,
    });
  } catch (error) {
    const status = error instanceof Error && error.message === 'UNAUTHENTICATED' ? 401 : 500;
    return NextResponse.json(
      { error: status === 401 ? 'Authentication required' : 'Notification dispatch failed' },
      { status },
    );
  }
}
