import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { ApiError } from '../utils/ApiError.js';

/**
 * Verifies a short-lived JWT access token from the Authorization header and
 * attaches the decoded principal to req.user. This is the coarse,
 * route-level RBAC gate described in
 * 05_Security_Compliance_Roles_Permissions.md Part A.2; see rbac.js for the
 * declarative permission-matrix layer.
 */
export function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const [scheme, token] = header.split(' ');

  if (scheme !== 'Bearer' || !token) {
    return next(ApiError.unauthorized('Missing or malformed Authorization header'));
  }

  try {
    const payload = jwt.verify(token, env.JWT_ACCESS_SECRET);
    req.user = payload;
    next();
  } catch (_err) {
    next(ApiError.unauthorized('Invalid or expired access token'));
  }
}

export default requireAuth;
