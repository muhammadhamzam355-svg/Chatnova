import {getMessaging} from 'firebase-admin/messaging';
import {NextResponse} from 'next/server';
import {adminDb,verifyBearer} from '@/lib/firebase-admin';
import {adminAuth} from '@/lib/firebase-admin';
export const runtime='nodejs';
export async function POST(request:Request){
 try{
  const token=await verifyBearer(request);
  if(token.email_verified!==true)return NextResponse.json({error:'Verified account required'},{status:403});
  const body=await request.json() as {conversationId?:string;messageId?:string};
  if(!body.conversationId||!body.messageId)return NextResponse.json({error:'Missing message reference'},{status:400});
  const db=adminDb(),conversationRef=db.collection('conversations').doc(body.conversationId);
  const conversation=await conversationRef.get(),members=conversation.data()?.memberIds as string[]|undefined;
  if(!conversation.exists||!members?.includes(token.uid))return NextResponse.json({error:'Conversation not found'},{status:404});
  const message=await conversationRef.collection('messages').doc(body.messageId).get();
  const data=message.data();
  if(!message.exists||data?.senderId!==token.uid)return NextResponse.json({error:'Message not found'},{status:404});
  const recipients=members.filter(uid=>uid!==token.uid);
  const deviceSnapshots=await Promise.all(recipients.map(uid=>db.collection('users').doc(uid).collection('devices').get()));
  const tokens=deviceSnapshots.flatMap(snapshot=>snapshot.docs.map(doc=>doc.id)).filter(Boolean);
  if(tokens.length===0)return NextResponse.json({sent:0});
  const response=await getMessaging(adminAuth().app).sendEachForMulticast({
   tokens,
   notification:{title:'New ChatNova message',body:String(data.text??'Attachment').slice(0,120)},
   data:{conversationId:body.conversationId,messageId:body.messageId,senderId:token.uid},
   android:{priority:'high',notification:{channelId:'chat_messages'}},
  });
  return NextResponse.json({sent:response.successCount,failed:response.failureCount});
 }catch(error){
  const status=error instanceof Error&&error.message==='UNAUTHENTICATED'?401:500;
  return NextResponse.json({error:status===401?'Authentication required':'Notification dispatch failed'},{status});
 }
}
