import { CameraError } from '../camera.error';

export interface DetectionCandidate {
  instanceId: string;
  label: string;
  box: { x1: number; y1: number; x2: number; y2: number };
  uncertainty: 'LOW' | 'MEDIUM' | 'HIGH';
}

export function validateDetection(value: unknown): DetectionCandidate[] {
  if (!Array.isArray(value) || value.length > 30) throw new CameraError('DETECTION_INVALID');
  const ids = new Set<string>();
  return value.map((item: unknown) => {
    if (!item || typeof item !== 'object') throw new CameraError('DETECTION_INVALID');
    const candidate = item as Partial<DetectionCandidate>;
    const box = candidate.box;
    if (
      typeof candidate.instanceId !== 'string' || !/^[a-zA-Z0-9_-]{1,80}$/u.test(candidate.instanceId) ||
      ids.has(candidate.instanceId) ||
      typeof candidate.label !== 'string' || !candidate.label.trim() || candidate.label.length > 120 ||
      !['LOW', 'MEDIUM', 'HIGH'].includes(candidate.uncertainty ?? '') ||
      !box || ![box.x1, box.y1, box.x2, box.y2].every((n) => typeof n === 'number' && Number.isFinite(n) && n >= 0 && n <= 1) ||
      box.x1 >= box.x2 || box.y1 >= box.y2
    ) throw new CameraError('DETECTION_INVALID');
    ids.add(candidate.instanceId);
    return {
      instanceId: candidate.instanceId,
      label: candidate.label.trim(),
      box: { x1: box.x1, y1: box.y1, x2: box.x2, y2: box.y2 },
      uncertainty: candidate.uncertainty,
    } as DetectionCandidate;
  });
}
