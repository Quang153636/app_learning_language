import sharp from 'sharp';
import { CameraError } from '../camera.error';

// Development envelope pending the B7 device/provider media gate.
export const CAMERA_UPLOAD_LIMIT = 8 * 1024 * 1024;
const MAX_PIXELS = 24_000_000;

export async function normalizeCameraImage(
  bytes: Buffer,
  mimeType: string,
): Promise<{ bytes: Buffer; width: number; height: number }> {
  if (!['image/jpeg', 'image/png'].includes(mimeType) || !bytes.length || bytes.length > CAMERA_UPLOAD_LIMIT)
    throw new CameraError('IMAGE_INVALID');
  try {
    const source = sharp(bytes, { limitInputPixels: MAX_PIXELS, failOn: 'error' });
    const metadata = await source.metadata();
    if (
      metadata.format !== (mimeType === 'image/jpeg' ? 'jpeg' : 'png') ||
      !metadata.width || !metadata.height ||
      metadata.width * metadata.height > MAX_PIXELS ||
      (metadata.orientation && (metadata.orientation < 1 || metadata.orientation > 8))
    ) throw new CameraError('IMAGE_INVALID');
    // Auto-orient before output. Re-encoding removes EXIF/GPS and other source metadata.
    const output = await source.rotate().jpeg({ quality: 85 }).toBuffer({ resolveWithObject: true });
    if (!output.info.width || !output.info.height || !output.data.length)
      throw new CameraError('IMAGE_INVALID');
    return { bytes: output.data, width: output.info.width, height: output.info.height };
  } catch {
    throw new CameraError('IMAGE_INVALID');
  }
}
