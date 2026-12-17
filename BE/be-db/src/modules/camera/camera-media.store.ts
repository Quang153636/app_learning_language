import { mkdir, readFile, readdir, stat, unlink, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { Inject, Injectable } from '@nestjs/common';
import { APP_CONFIG } from '../../platform/config/config.module';
import type { AppConfig } from '../../platform/config/app-config';

@Injectable()
export class CameraMediaStore {
  private readonly root: string;

  constructor(@Inject(APP_CONFIG) config: AppConfig) {
    // Local private storage only. Runtime config currently rejects production.
    this.root = resolve(__dirname, '../../../.temp', `camera-${config.environment}`);
  }

  async write(id: string, bytes: Buffer): Promise<string> {
    await mkdir(this.root, { recursive: true, mode: 0o700 });
    const name = `${id}.jpg`;
    await writeFile(join(this.root, name), bytes, { flag: 'wx', mode: 0o600 });
    return name;
  }

  async read(key: string): Promise<Buffer> {
    if (!/^[0-9a-f-]{36}\.jpg$/iu.test(key)) throw new Error('CAMERA_MEDIA_KEY_INVALID');
    return readFile(join(this.root, key));
  }

  async remove(key: string | null): Promise<void> {
    if (!key) return;
    if (!/^[0-9a-f-]{36}\.jpg$/iu.test(key)) throw new Error('CAMERA_MEDIA_KEY_INVALID');
    try { await unlink(join(this.root, key)); }
    catch (error) { if ((error as NodeJS.ErrnoException).code !== 'ENOENT') throw error; }
  }

  async sweepOrphans(liveKeys: ReadonlySet<string>, olderThan: Date): Promise<number> {
    let names: string[];
    try { names = await readdir(this.root); }
    catch (error) { if ((error as NodeJS.ErrnoException).code === 'ENOENT') return 0; throw error; }
    let count = 0;
    for (const name of names) {
      if (!/^[0-9a-f-]{36}\.jpg$/iu.test(name) || liveKeys.has(name)) continue;
      try {
        const info = await stat(join(this.root, name));
        if (info.mtime <= olderThan) { await this.remove(name); count++; }
      } catch (error) { if ((error as NodeJS.ErrnoException).code !== 'ENOENT') throw error; }
    }
    return count;
  }
}
