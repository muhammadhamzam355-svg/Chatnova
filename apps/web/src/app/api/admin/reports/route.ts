import { NextResponse } from 'next/server';
import { adminDb, verifyBearer } from '@/lib/firebase-admin';
export const runtime = 'nodejs';
async function authorize(request:Request) {
  const token = await verifyBearer(request);
  if (token.email_verified !== true) throw new Error('UNAUTHENTICATED');
  const admins = (process.env.ADMIN_UIDS ?? '').split(',').map(v=>v.trim()).filter(Boolean);
  if (token.admin !== true && !admins.includes(token.uid)) throw new Error('FORBIDDEN');
  return token;
}
export async function GET(request:Request) {
  try {
    await authorize(request);
    const status = new URL(request.url).searchParams.get('status') ?? 'open';
    if (!['open','reviewing','resolved','dismissed'].includes(status)) return NextResponse.json({error:'Invalid status'},{status:400});
    const snapshot = await adminDb().collection('reports').where('status','==',status).orderBy('createdAt','desc').limit(100).get();
    return NextResponse.json({reports:snapshot.docs.map(doc=>({id:doc.id,...doc.data(),createdAt:doc.data().createdAt?.toDate?.().toISOString?.() ?? null}))});
  } catch(error) {
    const code = error instanceof Error ? error.message : '';
    return NextResponse.json({error:code==='FORBIDDEN'?'Admin access required':'Unable to load reports'},{status:code==='FORBIDDEN'?403:401});
  }
}
export async function PATCH(request:Request) {
  try {
    const token = await authorize(request);
    const body = await request.json() as {reportId?:string;status?:string;note?:string};
    if (!body.reportId || !['reviewing','resolved','dismissed'].includes(body.status ?? '')) return NextResponse.json({error:'Invalid moderation update'},{status:400});
    await adminDb().collection('reports').doc(body.reportId).update({status:body.status,moderatorUid:token.uid,moderatorNote:(body.note??'').slice(0,1000),moderatedAt:new Date()});
    return NextResponse.json({success:true});
  } catch(error) {
    const code = error instanceof Error ? error.message : '';
    return NextResponse.json({error:code==='FORBIDDEN'?'Admin access required':'Unable to update report'},{status:code==='FORBIDDEN'?403:401});
  }
}
