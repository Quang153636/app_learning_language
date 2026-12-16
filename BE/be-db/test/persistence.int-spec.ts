import { randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';

describe('C0 PostgreSQL persistence seam', () => {
  let prisma: PrismaService;
  const dedupeKey = randomUUID();

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env));
    await prisma.$connect();
  });

  afterAll(async () => {
    await prisma?.durableJob.deleteMany({ where: { dedupeKey } });
    await prisma?.$disconnect();
  });

  const job = () => ({
    jobKind: 'foundation-check',
    sourceKind: 'test',
    sourceRef: 'c0',
    dedupeKey,
    dueAt: new Date('2026-12-15T00:00:00Z'),
    status: 'pending',
  });

  it('commits an intent once and rejects its duplicate identity', async () => {
    await prisma.$transaction(async (tx) => {
      await tx.durableJob.create({ data: job() });
    });
    await expect(prisma.durableJob.create({ data: job() })).rejects.toThrow();
    expect(await prisma.durableJob.count({ where: { dedupeKey } })).toBe(1);
  });

  it('rolls back a transaction without leaving a durable intent', async () => {
    const rollbackKey = randomUUID();
    await expect(
      prisma.$transaction(async (tx) => {
        await tx.durableJob.create({
          data: { ...job(), dedupeKey: rollbackKey },
        });
        throw new Error('abort foundation check');
      }),
    ).rejects.toThrow('abort foundation check');
    expect(
      await prisma.durableJob.count({ where: { dedupeKey: rollbackKey } }),
    ).toBe(0);
  });
});
