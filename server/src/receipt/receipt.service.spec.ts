import { BadRequestException } from '@nestjs/common';
import { Role } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { ClockService } from '../common/clock.service';
import { PrismaService } from '../prisma/prisma.service';
import type { ReceiptSettingsDto } from './dto/receipt.dto';
import { format, logoBytes, ReceiptService } from './receipt.service';

describe('ReceiptService', () => {
  const owner: AuthenticatedUser = {
    staffId: uuidv7(),
    sessionId: uuidv7(),
    deviceId: null,
    role: Role.OWNER,
    branchIds: [],
    permissions: ['settings.manage'],
  };
  const base: ReceiptSettingsDto = {
    design: 'classic_saver',
    tradeName: ' Panadería Los Hermanos ',
    legalName: '',
    rfc: 'abc010101aaa',
    address: 'Av. Alfredo del Mazo 4',
    phone: '',
    footer: 'Gracias',
    qrUrl: '',
  };

  let upsert: jest.Mock;
  let audit: jest.Mock<
    Promise<unknown>,
    [{ data: { data: Record<string, unknown> } }]
  >;
  let service: ReceiptService;

  beforeEach(() => {
    upsert = jest.fn((args: { create: Record<string, unknown> }) =>
      Promise.resolve({
        ...args.create,
        logo: args.create.logo ?? null,
        updatedAt: new Date('2026-12-19T08:00:00Z'),
      }),
    );
    audit = jest.fn<
      Promise<unknown>,
      [{ data: { data: Record<string, unknown> } }]
    >(() => Promise.resolve({}));
    const tx = { receiptSettings: { upsert }, auditLog: { create: audit } };
    const prisma = {
      receiptSettings: { findUnique: jest.fn(() => Promise.resolve(null)) },
      $transaction: (fn: (t: typeof tx) => unknown) => fn(tx),
    } as unknown as PrismaService;
    const clock = {
      now: () => new Date('2026-12-19T08:00:00Z'),
    } as ClockService;
    service = new ReceiptService(prisma, clock);
  });

  it('starts as the classic design with nothing filled in', async () => {
    const s = await service.get();
    expect(s.design).toBe('classic');
    expect(s.logo).toBeNull();
    expect(format(null).tradeName).toBe('');
  });

  it('saves trimmed details and logs the change without the logo', async () => {
    const logo = {
      width: 16,
      height: 2,
      data: Buffer.alloc(4).toString('base64'),
    };
    const s = await service.save(owner, { ...base, logo });
    expect(s.tradeName).toBe('Panadería Los Hermanos');
    expect(s.rfc).toBe('ABC010101AAA');
    expect(s.design).toBe('classic_saver');
    const logged = audit.mock.calls[0][0].data.data;
    expect(logged.logo).toBe('new');
    expect(JSON.stringify(logged)).not.toContain(logo.data);
  });

  it('turns away a logo whose bytes do not match its size', async () => {
    const logo = {
      width: 20,
      height: 2,
      data: Buffer.alloc(4).toString('base64'),
    };
    expect(logoBytes(20, 2)).toBe(6);
    await expect(service.save(owner, { ...base, logo })).rejects.toBeInstanceOf(
      BadRequestException,
    );
    expect(upsert).not.toHaveBeenCalled();
  });
});
