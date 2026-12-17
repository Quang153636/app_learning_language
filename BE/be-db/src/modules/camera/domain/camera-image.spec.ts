import sharp from 'sharp';
import { normalizeCameraImage } from './camera-image';

describe('camera image normalization', () => {
  it('orients a captured still, removes metadata and returns bounded JPEG', async () => {
    const input = await sharp({ create: { width: 12, height: 8, channels: 3, background: '#fff' } })
      .jpeg().withMetadata({ orientation: 6 }).toBuffer();
    const result = await normalizeCameraImage(input, 'image/jpeg');
    expect(result.width).toBe(8);
    expect(result.height).toBe(12);
    const metadata = await sharp(result.bytes).metadata();
    expect(metadata.exif).toBeUndefined();
    expect(metadata.orientation).toBeUndefined();
  });

  it('rejects malformed, unsupported and oversized uploads', async () => {
    await expect(normalizeCameraImage(Buffer.from('bad'), 'image/jpeg')).rejects.toMatchObject({ code: 'IMAGE_INVALID' });
    await expect(normalizeCameraImage(Buffer.from('bad'), 'image/gif')).rejects.toMatchObject({ code: 'IMAGE_INVALID' });
    await expect(normalizeCameraImage(Buffer.alloc(8 * 1024 * 1024 + 1), 'image/png')).rejects.toMatchObject({ code: 'IMAGE_INVALID' });
    const png = await sharp({ create: { width: 10, height: 10, channels: 3, background: '#fff' } }).png().toBuffer();
    await expect(normalizeCameraImage(png, 'image/jpeg')).rejects.toMatchObject({ code: 'IMAGE_INVALID' });
  });
});
