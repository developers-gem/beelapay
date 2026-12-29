import 'dotenv/config';
import { z } from 'zod';

/**
 * Validate process.env once at boot. Fail fast and loud rather than letting
 * a missing/malformed env var surface later as a confusing runtime error.
 */
const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'staging', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(4000),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  APP_VERSION: z.string().default('0.0.0'),

  MONGODB_URI: z.string().min(1, 'MONGODB_URI is required'),
  LEDGER_DATABASE_URL: z.string().min(1, 'LEDGER_DATABASE_URL is required'),

  JWT_ACCESS_SECRET: z.string().min(16, 'JWT_ACCESS_SECRET must be set and non-trivial'),
  JWT_ACCESS_TTL: z.string().default('15m'),
  JWT_REFRESH_SECRET: z.string().min(16, 'JWT_REFRESH_SECRET must be set and non-trivial'),
  JWT_REFRESH_TTL: z.string().default('30d'),

  WEB_APP_ORIGIN: z.string().default('http://localhost:5173'),

  RATE_LIMIT_WINDOW_MS: z.coerce.number().int().positive().default(60000),
  RATE_LIMIT_MAX: z.coerce.number().int().positive().default(100),

  // Identity/KYC module (M01/M02)
  OTP_TTL_SECONDS: z.coerce.number().int().positive().default(300),
  OTP_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  OTP_RESEND_COOLDOWN_SECONDS: z.coerce.number().int().positive().default(30),
  LOGIN_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  LOGIN_LOCKOUT_MINUTES: z.coerce.number().int().positive().default(15),
  PIN_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  PIN_LOCKOUT_MINUTES: z.coerce.number().int().positive().default(15),
  DOCUMENT_STORAGE_ROOT: z.string().default('./storage/private-documents'),
  DOCUMENT_SIGNING_SECRET: z.string().min(16, 'DOCUMENT_SIGNING_SECRET must be set and non-trivial'),
  DOCUMENT_MAX_SIZE_BYTES: z.coerce.number().int().positive().default(8 * 1024 * 1024),

  // Payment Orchestration module (M07) — HMAC secret used to sign and
  // verify mock payment-provider webhook callbacks (bank/SSIPSS, MoMo,
  // mGurush). A real integration would use a per-provider secret issued by
  // that provider; one shared sandbox secret is sufficient here since every
  // "provider" in this phase is a mock we control ourselves.
  PAYMENT_PROVIDER_WEBHOOK_SECRET: z.string().min(16, 'PAYMENT_PROVIDER_WEBHOOK_SECRET must be set and non-trivial'),
  // How long a payment may sit in PROCESSING/PENDING awaiting a provider
  // callback before it is eligible for manual exception recovery.
  PAYMENT_STALE_PENDING_MINUTES: z.coerce.number().int().positive().default(30),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  console.error('Invalid environment configuration:', parsed.error.flatten().fieldErrors);
  process.exit(1);
}

export const env = parsed.data;
export default env;
