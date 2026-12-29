import { User } from '../../models/user.model.js';
import { ApiError } from '../../utils/ApiError.js';
import { recordAudit } from '../../utils/audit.js';

/**
 * Account-status management (brief item 12), restricted to
 * ACCOUNT_STATUS_MANAGER_ROLES at the route layer (rbac.js).
 */
export async function changeAccountStatus({ userId, status, reason, actorId, actorRoles }, ctx = {}) {
  const user = await User.findById(userId);
  if (!user) throw ApiError.notFound('User not found');

  const before = user.status;
  user.status = status;
  await user.save();

  await recordAudit({
    actor: { sub: actorId, roles: actorRoles },
    action: 'admin.account_status.changed',
    entityType: 'User',
    entityId: userId,
    correlationId: ctx.correlationId,
    before: { status: before },
    after: { status, reason },
  });

  return { id: user.id, status: user.status };
}

export default { changeAccountStatus };
