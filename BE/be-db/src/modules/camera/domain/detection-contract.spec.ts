import { validateDetection } from './detection-contract';

describe('detection contract', () => {
  it('keeps two instances with the same label and distinct boxes', () => {
    const candidates = validateDetection([
      { instanceId: 'a', label: 'cup', box: { x1: 0.1, y1: 0.1, x2: 0.3, y2: 0.4 }, uncertainty: 'LOW' },
      { instanceId: 'b', label: 'cup', box: { x1: 0.6, y1: 0.1, x2: 0.8, y2: 0.4 }, uncertainty: 'HIGH' },
    ]);
    expect(candidates).toHaveLength(2);
  });

  it('rejects duplicated instance IDs and boxes outside the oriented image', () => {
    expect(() => validateDetection([
      { instanceId: 'same', label: 'cup', box: { x1: 0, y1: 0, x2: 0.2, y2: 0.2 }, uncertainty: 'LOW' },
      { instanceId: 'same', label: 'cup', box: { x1: 0.5, y1: 0, x2: 0.7, y2: 0.2 }, uncertainty: 'LOW' },
    ])).toThrow();
    expect(() => validateDetection([{ instanceId: 'a', label: 'cup', box: { x1: 0, y1: 0, x2: 1.2, y2: 1 }, uncertainty: 'LOW' }])).toThrow();
  });
});
