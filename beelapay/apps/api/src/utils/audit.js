import { AuditEvent } from '../models/auditEvent.model.js';
import { logger } from '../config/logger.js';

/**
 * Single entry point for writing audit events, so "every sensitive action
 * is audited" (brief's security requirements) is enforced by habit at one
 * call site rather than scattered ad hoc logging. Failing to write an audit
 * record must never fail the user-facing request, so errors here are
 * caught and logged, not thrown.
 */
export async function recordAudit({
  actor,
  action,
  entityType,
  entityId,
  correlationId,
  before = null,
  after = null,
  ipAddress = null,
  approval = null,
}) {
  try {
    await AuditEvent.create({
      actorId: actor?.sub || actor?.id || null,
      actorRoles: actor?.roles || [],
      action,
      entityType,
      entityId: String(entityId),
      correlationId,
      before,
      after,
      ipAddress,
      approval,
    });
  } catch (err) {
    logger.error({ err, action, entityType, entityId }, 'Failed to write audit event');
  }
}

export default recordAudit;
