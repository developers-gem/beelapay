#!/usr/bin/env node
/**
 * Creates a staff account, or gives a role to an existing one. Staff roles can't
 * be given from the website or the app, so the first admin has to come from here.
 *
 *   node scripts/create-staff.js --phone +211900000001 --name "Admin" --role super_admin
 *
 * A new account gets a random password, printed once.
 */
import crypto from 'node:crypto';
import { parseArgs } from 'node:util';
import bcrypt from 'bcryptjs';
import { registerRequestSchema } from '@beelapay/api-contracts/schemas';
import { connectMongo, disconnectMongo } from '../src/config/db.js';
import { ADMIN_PORTAL_ROLES, ROLES } from '../src/constants/roles.js';
import { ACCOUNT_STATUS } from '../src/constants/status.js';
import { User } from '../src/models/user.model.js';
import { recordAudit } from '../src/utils/audit.js';

const { values } = parseArgs({
  options: {
    phone: { type: 'string' },
    name: { type: 'string' },
    role: { type: 'string', default: ROLES.SUPER_ADMIN },
    country: { type: 'string', default: 'SS' },
  },
});

function fail(message) {
  console.error(message);
  process.exit(1);
}

if (!ADMIN_PORTAL_ROLES.includes(values.role)) fail(`--role must be one of: ${ADMIN_PORTAL_ROLES.join(', ')}`);

const password = crypto.randomBytes(12).toString('base64url');
const details = registerRequestSchema.safeParse({
  phone: values.phone,
  legalName: values.name ?? 'BeelaPay staff',
  residenceCountry: values.country,
  password,
});
if (!details.success) fail(`Check --phone and --name: ${details.error.issues.map((i) => i.message).join('; ')}`);

await connectMongo();
await User.init(); // the unique phone index must exist before the first account does

const { phone, legalName, residenceCountry } = details.data;
let user = await User.findOne({ phone });
const isNew = !user;

if (isNew) {
  user = await User.create({
    phone,
    legalName,
    residenceCountry,
    passwordHash: await bcrypt.hash(password, 12),
    phoneVerified: true,
    status: ACCOUNT_STATUS.ACTIVE,
    roles: [values.role],
  });
} else {
  if (!user.phoneVerified) fail('That phone number has not finished signing up, so its owner is not confirmed.');
  user.roles = [...new Set([...user.roles, values.role])];
  await user.save();
}

await recordAudit({
  actor: null,
  action: isNew ? 'staff.created' : 'staff.role_added',
  entityType: 'User',
  entityId: user.id,
  correlationId: crypto.randomUUID(),
  after: { role: values.role },
});
await disconnectMongo();

console.log(`\n${isNew ? 'Created' : 'Updated'} ${phone} with the role ${values.role}.`);
console.log(isNew ? `Password: ${password}\nIt is not shown again.\n` : 'Their password has not changed. They need to sign in again.\n');
