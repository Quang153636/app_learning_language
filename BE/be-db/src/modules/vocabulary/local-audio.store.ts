import { Injectable } from '@nestjs/common';

// Process-local fixture media only. Expiration and process restart make it unavailable.
@Injectable()
export class LocalAudioStore {
  private readonly entries = new Map<string, { bytes: Buffer; expiresAt: number }>();
  put(key: string, bytes: Buffer): void {
    if (!/^PRONUNCIATION:(VOCABULARY_ITEM|VOCABULARY_DRAFT):[0-9a-f-]{36}:[1-9][0-9]*$/u.test(key) ||
      bytes.length < 44 || bytes.length > 1_000_000 || bytes.toString('ascii', 0, 4) !== 'RIFF' || bytes.toString('ascii', 8, 12) !== 'WAVE')
      throw new Error('TTS_FIXTURE_INVALID');
    this.entries.set(key, { bytes: Buffer.from(bytes), expiresAt: Date.now() + 60 * 60_000 });
  }
  read(key: string): Buffer | null {
    const entry = this.entries.get(key);
    if (!entry) return null;
    if (entry.expiresAt <= Date.now()) { this.entries.delete(key); return null; }
    return Buffer.from(entry.bytes);
  }
  remove(key: string): void { this.entries.delete(key); }
  sweep(): number {
    let removed = 0;
    for (const [key, entry] of this.entries) if (entry.expiresAt <= Date.now()) { this.entries.delete(key); removed++; }
    return removed;
  }
}
