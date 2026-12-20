import { CameraController } from './camera.controller';
import type { CameraService } from './camera.service';
import type { AppConfig } from '../../platform/config/app-config';
import type { AuthenticatedRequest } from '../identity-access/auth-session.guard';
import type { Response } from 'express';

describe('C01 local fixture purpose', () => {
  const actor = { accountId: 'test-account', sessionId: 'test-session' };
  const request = { authContext: { actor } } as AuthenticatedRequest;
  const reply = { setHeader: jest.fn() } as unknown as Response;
  const file = { buffer: Buffer.from('synthetic'), mimetype: 'image/png' };
  const accepted = { requestId: 'request-1' };

  it('forwards a deliberate local-only choice without recording Cloud consent', async () => {
    const submit = jest.fn().mockResolvedValue(accepted);
    const config = {
      environment: 'development',
      d7LocalAiFixtureManifest: 'approved-manifest.json',
    } as AppConfig;
    const controller = new CameraController(
      { submit } as unknown as CameraService,
      config,
    );
    await controller.submit(
      request,
      reply,
      'environment-1',
      '1',
      'intent-1',
      undefined,
      'true',
      file,
    );
    expect(submit).toHaveBeenCalledWith(
      actor,
      'environment-1',
      1n,
      'intent-1',
      false,
      file,
      true,
    );
  });

  it('refuses local-only choice when the D7 fixture is not configured', async () => {
    const submit = jest.fn();
    const controller = new CameraController(
      { submit } as unknown as CameraService,
      { environment: 'development' } as AppConfig,
    );
    await expect(
      controller.submit(
        request,
        reply,
        'environment-1',
        '1',
        'intent-2',
        undefined,
        'true',
        file,
      ),
    ).rejects.toThrow('CLOUD_CHOICE_REQUIRED');
    expect(submit).not.toHaveBeenCalled();
  });
});
