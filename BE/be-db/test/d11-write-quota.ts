import { Injectable, type CanActivate, type ExecutionContext } from '@nestjs/common';
import { AuthHttpError } from '../src/modules/identity-access/auth-http.error';
import type { AuthenticatedRequest } from '../src/modules/identity-access/auth-session.guard';

// Single-process D11 harness bound. A production limiter needs separate proof.
@Injectable()
export class D11WriteQuota implements CanActivate {
  private readonly buckets = new Map<string, number[]>();

  canActivate(context: ExecutionContext): boolean {
    const http = context.switchToHttp();
    const req = http.getRequest<AuthenticatedRequest>();
    const now = Date.now();
    for (const [key, times] of this.buckets) {
      while (times.length && times[0] <= now - 60000) times.shift();
      if (!times.length) this.buckets.delete(key);
    }
    const actor = req.authContext.accountId;
    const purpose = context.getHandler().name;
    const keys: [string, number][] = [
      ['all', 200],
      [`source:${req.socket.remoteAddress}`, 100],
      [`actor:${actor}`, 30],
      [`${purpose}:${actor}`, 8],
    ];
    let wait = 0;
    for (const [key, limit] of keys) {
      const times = this.buckets.get(key);
      if (times && times.length >= limit) wait = Math.max(wait, times[0] + 60000 - now);
    }
    if (wait > 0) {
      http.getResponse<{ setHeader(name: string, value: string): void }>()
        .setHeader('Retry-After', String(Math.ceil(wait / 1000)));
      throw new AuthHttpError('RATE_LIMITED', 429);
    }
    for (const [key] of keys) {
      const times = this.buckets.get(key) ?? [];
      times.push(now);
      this.buckets.set(key, times);
    }
    return true;
  }
}
