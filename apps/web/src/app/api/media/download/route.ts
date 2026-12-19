import {GetObjectCommand} from '@aws-sdk/client-s3';
import {getSignedUrl} from '@aws-sdk/s3-request-presigner';
import {NextResponse} from 'next/server';
import {adminDb,verifyBearer} from '@/lib/firebase-admin';
import {storageClient,storageConfig} from '@/lib/storage';
export const runtime='nodejs';
export async function GET(request:Request){
 try{
  const token=await verifyBearer(request);
  if(token.email_verified!==true)return NextResponse.json({error:'Verified account required'},{status:403});
  const url=new URL(request.url),conversationId=url.searchParams.get('conversationId'),messageId=url.searchParams.get('messageId');
  if(!conversationId||!messageId)return NextResponse.json({error:'Missing message reference'},{status:400});
  const db=adminDb(),conversation=await db.collection('conversations').doc(conversationId).get();
  const members=conversation.data()?.memberIds as string[]|undefined;
  if(!conversation.exists||!members?.includes(token.uid))return NextResponse.json({error:'Not found'},{status:404});
  const message=await db.collection('conversations').doc(conversationId).collection('messages').doc(messageId).get();
  const data=message.data(),key=data?.storageKey as string|undefined;
  if(!message.exists||!key||data?.deleted===true||!key.startsWith(`users/${String(data?.senderId ?? '')}/uploads/`))return NextResponse.json({error:'Media not found'},{status:404});
  const config=storageConfig();
  const signed=await getSignedUrl(storageClient(),new GetObjectCommand({Bucket:config.bucket,Key:key}),{expiresIn:120});
  return NextResponse.json({downloadUrl:signed,expiresIn:120});
 }catch(error){
  const status=error instanceof Error&&error.message==='UNAUTHENTICATED'?401:500;
  return NextResponse.json({error:status===401?'Authentication required':'Unable to prepare media download'},{status});
 }
}
