import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import type { Request } from 'express';
import { AuthService } from './auth.service';
import type { AuthorizedAccountActor } from './actor-context';

export interface AuthenticatedRequest extends Request {
  authContext: {
    accountId: string;
    sessionId: string;
    actor: AuthorizedAccountActor;
  };
  authToken: string;
}

@Injectable()
export class AuthSessionGuard implements CanActivate {
  constructor(private readonly auth: AuthService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const match = /^Bearer ([0-9a-f]{64})$/u.exec(
      request.header('authorization') ?? '',
    );
    if (!match) throw new UnauthorizedException();
    try {
      const identity = await this.auth.resolveSession(match[1]);
      request.authToken = match[1];
      request.authContext = {
        ...identity,
        actor: {
          accountId: identity.accountId,
          sessionId: identity.sessionId,
        } as AuthorizedAccountActor,
      };
      return true;
    } catch {
      throw new UnauthorizedException();
    }
  }
}
