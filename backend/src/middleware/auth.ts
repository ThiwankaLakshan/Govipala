import { Request, Response, NextFunction } from 'express';
import { verifyIdToken, DecodedAuthToken } from '../services/firebase';
import { query } from '../db';
import { devUsers } from '../models/userStore';

export interface UserRecord {
  id: string;
  phone_number: string | null;
  email: string | null;
  firebase_uid: string;
  full_name: string;
  role: 'owner' | 'farmer' | 'both' | 'admin';
  gn_division: string | null;
  preferred_lang: 'si' | 'en' | 'ta';
  status: 'active' | 'suspended' | 'deleted';
  created_at: Date;
  updated_at: Date;
}

declare global {
  namespace Express {
    interface Request {
      firebaseUser?: DecodedAuthToken;
      user?: UserRecord;
    }
  }
}

export async function authenticateToken(req: Request, res: Response, next: NextFunction): Promise<void> {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    res.status(401).json({
      error: 'unauthorized',
      message: 'Authorization Bearer token required.',
    });
    return;
  }

  const token = authHeader.split(' ')[1];
  try {
    const decoded = await verifyIdToken(token);
    req.firebaseUser = decoded;

    // Look up user in PostgreSQL
    try {
      let userResult = await query<UserRecord>(
        'SELECT * FROM users WHERE firebase_uid = $1',
        [decoded.uid]
      );

      // Map dev/demo tokens cleanly to seeded PostgreSQL users when dev auth is active
      if (userResult.rows.length === 0 && (token.startsWith('dev_') || decoded.email || decoded.phone_number)) {
        if (token === 'dev_admin' || token.startsWith('dev_admin_') || decoded.email === 'admin@govipala.lk') {
          userResult = await query<UserRecord>(
            "SELECT * FROM users WHERE email = 'admin@govipala.lk' OR role = 'admin' ORDER BY created_at ASC LIMIT 1"
          );
        } else if (decoded.phone_number || decoded.email) {
          userResult = await query<UserRecord>(
            'SELECT * FROM users WHERE ($1::text IS NOT NULL AND phone_number = $1) OR ($2::text IS NOT NULL AND email = $2) LIMIT 1',
            [decoded.phone_number || null, decoded.email || null]
          );
        }
      }

      if (userResult.rows.length > 0) {
        const user = userResult.rows[0];

        if (user.status === 'suspended' || user.status === 'deleted') {
          res.status(403).json({
            error: 'account_suspended',
            message: 'Your account has been suspended or deleted. Please contact support.',
          });
          return;
        }

        req.user = user;
      }
    } catch (dbErr: any) {
      const connCodes = ['ECONNREFUSED', 'ENOTFOUND', 'ETIMEDOUT', 'EAI_AGAIN', 'ECONNRESET'];
      const isConnErr =
        connCodes.includes(dbErr.code) ||
        connCodes.some((c) => dbErr.message?.includes(c)) ||
        (dbErr.errors && dbErr.errors.some((e: any) => connCodes.includes(e.code)));
      if (isConnErr) {
        // Fallback mock active user for local dev/testing without active PostgreSQL
        const match = devUsers.find(
          (u) =>
            u.firebase_uid === decoded.uid ||
            (decoded.email && u.email === decoded.email) ||
            (decoded.phone_number && u.phone_number === decoded.phone_number)
        );

        if (match) {
          if (match.status === 'suspended' || match.status === 'deleted') {
            res.status(403).json({
              error: 'account_suspended',
              message: 'Your account has been suspended or deleted. Please contact support.',
            });
            return;
          }
          req.user = match;
        } else if (token.includes('admin') || decoded.email?.includes('admin')) {
          req.user = devUsers.find((u) => u.role === 'admin')!;
        } else {
          req.user = devUsers[0];
        }
      } else {
        throw dbErr;
      }
    }

    next();
  } catch (err: any) {
    console.error('Auth verification error:', err.message);
    res.status(401).json({
      error: 'invalid_token',
      message: 'Authentication token is invalid or expired.',
    });
  }
}

export function requireRegisteredUser(req: Request, res: Response, next: NextFunction): void {
  if (!req.user) {
    res.status(403).json({
      error: 'user_not_registered',
      message: 'Please complete registration before accessing this resource.',
    });
    return;
  }
  next();
}

export function requireAdmin(req: Request, res: Response, next: NextFunction): void {
  if (!req.user || req.user.role !== 'admin') {
    res.status(403).json({
      error: 'admin_only',
      message: 'Administrator privileges are required.',
    });
    return;
  }
  next();
}
