import { randomUUID } from 'node:crypto';
import { PutObjectCommand } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { NextResponse } from 'next/server';
import { z } from 'zod';
import { verifyBearer } from '@/lib/firebase-admin';
import { storageClient, storageConfig } from '@/lib/storage';
export const runtime = 'nodejs';
const schema = z.object({ fileName:z.string().min(1).max(180), contentType:z.enum(['image/jpeg','image/png','image/webp','video/mp4','audio/mpeg','audio/mp4','audio/ogg','application/pdf','application/octet-stream']), size:z.number().int().positive().max(100*1024*1024) });
export async function POST(request:Request) {
  try {
    const user = await verifyBearer(request);
    if (user.email_verified !== true) return NextResponse.json({error:'Verified account required'},{status:403});
    const parsed = schema.safeParse(await request.json());
    if (!parsed.success) return NextResponse.json({error:'Invalid upload request',issues:parsed.error.flatten()},{status:400});
    const config = storageConfig();
    const suffix = parsed.data.fileName.toLowerCase().match(/\.[a-z0-9]{1,8}$/)?.[0] ?? '';
    const key = `users/${user.uid}/uploads/${new Date().toISOString().slice(0,10)}/${randomUUID()}${suffix}`;
    const command = new PutObjectCommand({Bucket:config.bucket,Key:key,ContentType:parsed.data.contentType,ContentLength:parsed.data.size,Metadata:{owner:user.uid,declaredsize:String(parsed.data.size)}});
    const uploadUrl = await getSignedUrl(storageClient(),command,{expiresIn:300});
    return NextResponse.json({uploadUrl,key,expiresIn:300,publicUrl:config.publicBaseUrl ? `${config.publicBaseUrl}/${key}` : null});
  } catch(error) {
    const status = error instanceof Error && error.message === 'UNAUTHENTICATED' ? 401 : 500;
    return NextResponse.json({error:status===401?'Authentication required':'Unable to prepare upload'},{status});
  }
}
