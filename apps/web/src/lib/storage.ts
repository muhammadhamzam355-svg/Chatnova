import 'server-only';
import { S3Client } from '@aws-sdk/client-s3';
const keys = ['B2_ENDPOINT','B2_REGION','B2_BUCKET','B2_KEY_ID','B2_APPLICATION_KEY'] as const;
export function storageConfig() {
  const missing = keys.filter((key) => !process.env[key]);
  if (missing.length) throw new Error('Storage service is not configured.');
  return { endpoint: process.env.B2_ENDPOINT!, region: process.env.B2_REGION!, bucket: process.env.B2_BUCKET!, publicBaseUrl: process.env.B2_PUBLIC_BASE_URL?.replace(/\/$/, '') ?? null };
}
export function storageClient() {
  const config = storageConfig();
  return new S3Client({ endpoint: config.endpoint, region: config.region, forcePathStyle: true,
    credentials: { accessKeyId: process.env.B2_KEY_ID!, secretAccessKey: process.env.B2_APPLICATION_KEY! } });
}
