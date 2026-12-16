import type { LoggerService } from '@nestjs/common';

const sensitiveKey =
  /password|secret|token|authorization|api.?key|otp|proof|credential/i;

export function sanitizeLogValue(value: unknown): unknown {
  if (typeof value === 'string') {
    return value
      .replace(/postgres(?:ql)?:\/\/[^\s]+/gi, '[REDACTED_URL]')
      .replace(/Bearer\s+[^\s]+/gi, 'Bearer [REDACTED]');
  }
  if (Array.isArray(value)) return value.map(sanitizeLogValue);
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [
        key,
        sensitiveKey.test(key) ? '[REDACTED]' : sanitizeLogValue(item),
      ]),
    );
  }
  return value;
}

export class SafeLogger implements LoggerService {
  private write(level: string, message: unknown, context?: string): void {
    const line = JSON.stringify({
      level,
      context,
      message: sanitizeLogValue(message),
    });
    (level === 'error' ? process.stderr : process.stdout).write(`${line}\n`);
  }

  log(message: unknown, context?: string): void {
    this.write('info', message, context);
  }
  error(message: unknown, context?: string): void {
    this.write('error', message, context);
  }
  warn(message: unknown, context?: string): void {
    this.write('warn', message, context);
  }
  debug(message: unknown, context?: string): void {
    this.write('debug', message, context);
  }
  verbose(message: unknown, context?: string): void {
    this.write('trace', message, context);
  }
  fatal(message: unknown, context?: string): void {
    this.write('error', message, context);
  }
}
