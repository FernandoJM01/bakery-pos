import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { PrismaClient, Role } from '@prisma/client';
import { randomBytes } from 'crypto';
import type { Server } from 'http';
import request from 'supertest';
import { v7 as uuidv7 } from 'uuid';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/app.setup';
import {
  hashPassword,
  hashPin,
  hashTokenWithPepper,
} from '../src/common/crypto';
import { validateResponseAgainstContract } from './contract-validator';

const tag = () => randomBytes(4).toString('hex');

interface PushResult {
  id: string;
  status: string;
  message: string | null;
}

interface NoPinItem {
  id: string;
  state: string;
  urgent: boolean;
  outsideRules: boolean;
  slipFolio: string | null;
  reviewNote: string | null;
}

interface Page {
  items: NoPinItem[];
  pendingCount: number;
}

interface Detail {
  cash: { expectedCents: number };
  movements: { id: string; noPin: boolean }[];
}

const COUNT_1000 = [{ denominationCents: 50000, quantity: 2 }];

const DEFAULTS = {
  cashInNoPin: true,
  cashOutNoPinLimitCents: 100000,
  safeDropNoPin: true,
  bankDropNoPin: true,
  allowUrgent: true,
  mermaPieceLimit: 20,
  mermaValueLimitCents: 20000,
};

/** Caja sin PIN (Fernando, 30 Dec 2026). */
describe('Caja sin PIN (e2e)', () => {
  let app: INestApplication;
  let server: Server;
  const prisma = new PrismaClient();
  let ownerToken: string;
  let managerToken: string;
  let otherManagerToken: string;
  let cashierId: string;
  let bakerId: string;
  let deviceToken: string;

  const password = 'NoPinPass123!';

  const record = (type: string, payload: Record<string, unknown>) => ({
    id: uuidv7(),
    type,
    occurredAt: new Date().toISOString(),
    payload,
  });

  async function pushOne(r: unknown): Promise<PushResult> {
    const res = await request(server)
      .post('/v1/sync/push')
      .set('X-Device-Token', deviceToken)
      .send({ records: [r] });
    expect(res.status).toBe(200);
    return (res.body as { results: PushResult[] }).results[0];
  }

  const noPin = (shiftId: string, extra: Record<string, unknown>) =>
    record('cash.movement', {
      shiftId,
      kind: 'OUT',
      amountCents: 10000,
      reason: 'PURCHASE',
      note: 'Gas',
      payee: 'Don Beto',
      staffId: cashierId,
      approverStaffId: null,
      noPin: true,
      ...extra,
    });

  /** The app's role may not delete: put the defaults back instead. */
  const reset = (data: Partial<typeof DEFAULTS> = {}) =>
    prisma.cashSettings.upsert({
      where: { id: 'default' },
      create: { id: 'default', ...DEFAULTS, ...data },
      update: { ...DEFAULTS, ...data },
    });

  const list = (token: string, query = '') =>
    request(server)
      .get(`/v1/cash/no-pin${query}`)
      .set('Authorization', `Bearer ${token}`);

  beforeAll(async () => {
    const branchId = (
      await prisma.branch.create({
        data: {
          id: uuidv7(),
          code: `N${tag().toUpperCase()}`,
          name: 'Sin PIN',
        },
      })
    ).id;
    const otherBranchId = (
      await prisma.branch.create({
        data: { id: uuidv7(), code: `O${tag().toUpperCase()}`, name: 'Otra' },
      })
    ).id;
    const passwordHash = await hashPassword(password);
    const staff = async (role: Role, inBranch: string, withEmail = false) => {
      const { pinHash, offlinePinVerifier } = await hashPin('1234');
      return prisma.staff.create({
        data: {
          id: uuidv7(),
          fullName: `Sin PIN ${role}`,
          displayName: role,
          role,
          email: withEmail ? `${tag()}-nopin@bakery.local` : null,
          passwordHash: withEmail ? passwordHash : null,
          pinHash,
          offlinePinVerifier,
          pinUpdatedAt: new Date(),
          staffBranches: { create: [{ branchId: inBranch }] },
        },
      });
    };
    const owner = await staff(Role.OWNER, branchId, true);
    const manager = await staff(Role.BRANCH_MANAGER, branchId, true);
    const otherManager = await staff(Role.BRANCH_MANAGER, otherBranchId, true);
    cashierId = (await staff(Role.CASHIER, branchId)).id;
    bakerId = (await staff(Role.BAKER, branchId)).id;
    deviceToken = randomBytes(32).toString('hex');
    await prisma.device.create({
      data: {
        id: uuidv7(),
        branchId,
        name: `Caja ${tag()}`,
        type: 'TILL',
        status: 'ACTIVE',
        tokenHash: hashTokenWithPepper(
          deviceToken,
          process.env.DEVICE_TOKEN_PEPPER!,
        ),
      },
    });

    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleRef.createNestApplication();
    configureApp(app);
    await app.init();
    server = app.getHttpServer() as Server;

    const login = async (email: string | null) =>
      (
        (
          await request(server)
            .post('/v1/auth/password-login')
            .send({ email, password })
        ).body as { accessToken: string }
      ).accessToken;
    ownerToken = await login(owner.email);
    managerToken = await login(manager.email);
    otherManagerToken = await login(otherManager.email);
    await reset();
  });

  afterAll(async () => {
    await reset();
    await app?.close();
    await prisma.$disconnect();
  });

  it('the tills get the rules; only the owner changes them', async () => {
    const till = await request(server)
      .get('/v1/cash/settings')
      .set('X-Device-Token', deviceToken);
    expect(till.status).toBe(200);
    expect(till.body).toMatchObject(DEFAULTS);
    expect(
      validateResponseAgainstContract({
        path: '/v1/cash/settings',
        method: 'GET',
        status: 200,
        body: till.body,
      }).errors ?? [],
    ).toEqual([]);

    const denied = await request(server)
      .put('/v1/cash/settings')
      .set('Authorization', `Bearer ${managerToken}`)
      .send(DEFAULTS);
    expect(denied.status).toBe(403);

    const bad = await request(server)
      .put('/v1/cash/settings')
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ ...DEFAULTS, cashOutNoPinLimitCents: -1 });
    expect(bad.status).toBe(400);

    const saved = await request(server)
      .put('/v1/cash/settings')
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ ...DEFAULTS, mermaPieceLimit: 30 });
    expect(saved.status).toBe(200);
    const body = saved.body as { mermaPieceLimit: number; updatedAt: string };
    expect(body.mermaPieceLimit).toBe(30);
    expect(body.updatedAt).not.toBeNull();
    const audit = await prisma.auditLog.findFirst({
      where: { action: 'settings.cash_changed' },
      orderBy: { occurredAt: 'desc' },
    });
    expect(audit?.data).toMatchObject({ mermaPieceLimit: 30 });
    await reset();
  });

  it('a cashier puts cash in and takes it out without a PIN; the server counts the limit and flags, never rejects', async () => {
    const open = record('shift.opened', {
      staffId: cashierId,
      floatCents: 100000,
      count: COUNT_1000,
    });
    expect((await pushOne(open)).status).toBe('APPLIED');
    const shiftId = open.id;

    // Without noPin a cashier still needs a manager; a baker never may.
    const old = noPin(shiftId, { noPin: undefined });
    expect((await pushOne(old)).message).toContain('lacks cash.movement');
    const baker = noPin(shiftId, { staffId: bakerId });
    expect((await pushOne(baker)).status).toBe('QUARANTINED');

    const cashIn = noPin(shiftId, {
      kind: 'IN',
      reason: 'CHANGE_RETURN',
      amountCents: 50000,
      note: null,
      payee: null,
    });
    const gas = noPin(shiftId, {
      amountCents: 60000,
      slipFolio: 'S-T1-000001',
    });
    const bags = noPin(shiftId, { amountCents: 30000, note: 'Bolsas' });
    const drop = noPin(shiftId, {
      reason: 'SAFE_DROP',
      amountCents: 200000,
      note: null,
      payee: null,
    });
    // 600 + 300 = 900 of 1,000: this one passes the limit (offline, say).
    const over = noPin(shiftId, { amountCents: 20000, note: 'Leche' });
    const urgent = noPin(shiftId, {
      reason: 'SUPPLIER_PAYMENT',
      amountCents: 120000,
      note: null,
      payee: 'Harinera del Valle',
      urgent: true,
      urgentReason: 'El proveedor no deja la harina sin pago',
    });
    for (const r of [cashIn, gas, bags, drop, over, urgent]) {
      expect((await pushOne(r)).status).toBe('APPLIED');
    }
    const stored = await prisma.cashMovement.findMany({
      where: { shiftId },
      orderBy: { occurredAt: 'asc' },
    });
    const by = (id: string) => stored.find((m) => m.id === id)!;
    expect(by(gas.id)).toMatchObject({
      noPin: true,
      outsideRules: false,
      slipFolio: 'S-T1-000001',
      approverStaffId: null,
    });
    expect(by(bags.id).outsideRules).toBe(false);
    expect(by(drop.id).outsideRules).toBe(false);
    expect(by(over.id).outsideRules).toBe(true);
    expect(by(urgent.id)).toMatchObject({
      urgent: true,
      outsideRules: false,
      urgentReason: 'El proveedor no deja la harina sin pago',
    });
    expect(by(cashIn.id).noPin).toBe(true);

    // A drop whose toggle the owner turned off is flagged too.
    await reset({ bankDropNoPin: false });
    const bank = noPin(shiftId, {
      reason: 'BANK_DROP',
      amountCents: 10000,
      note: null,
    });
    expect((await pushOne(bank)).status).toBe('APPLIED');
    expect(
      (await prisma.cashMovement.findUniqueOrThrow({ where: { id: bank.id } }))
        .outsideRules,
    ).toBe(true);
    await reset();

    const audit = await prisma.auditLog.findFirstOrThrow({
      where: {
        action: 'cash.movement',
        data: { path: ['movementId'], equals: urgent.id },
      },
    });
    expect(audit.data).toMatchObject({ noPin: true, urgent: true });

    // The owner's list: Urgente first, then Por revisar, the entrada as Aviso.
    const page = await list(ownerToken);
    expect(page.status).toBe(200);
    expect(
      validateResponseAgainstContract({
        path: '/v1/cash/no-pin',
        method: 'GET',
        status: 200,
        body: page.body,
      }).errors ?? [],
    ).toEqual([]);
    const mine = (page.body as Page).items.filter(
      (i) => stored.some((m) => m.id === i.id) || i.id === bank.id,
    );
    expect(mine.map((i) => i.state)).toEqual([
      'URGENT',
      'URGENT',
      'URGENT',
      'PENDING',
      'PENDING',
      'PENDING',
      'NOTICE',
    ]);
    expect((page.body as Page).pendingCount).toBeGreaterThanOrEqual(6);

    // Another branch's manager doesn't see them or review them.
    const other = await list(otherManagerToken);
    expect((other.body as Page).items.some((i) => i.id === gas.id)).toBe(false);
    const hidden = await request(server)
      .post(`/v1/cash/no-pin/${gas.id}/review`)
      .set('Authorization', `Bearer ${otherManagerToken}`)
      .send({ outcome: 'REVIEWED' });
    expect(hidden.status).toBe(404);

    const reviewed = await request(server)
      .post(`/v1/cash/no-pin/${gas.id}/review`)
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ outcome: 'REVIEWED', note: 'Bien. Pedir factura.' });
    expect(reviewed.status).toBe(200);
    expect(reviewed.body).toMatchObject({
      state: 'REVIEWED',
      reviewNote: 'Bien. Pedir factura.',
    });
    expect(
      validateResponseAgainstContract({
        path: '/v1/cash/no-pin/{movementId}/review',
        method: 'POST',
        status: 200,
        body: reviewed.body,
      }).errors ?? [],
    ).toEqual([]);
    const twice = await request(server)
      .post(`/v1/cash/no-pin/${gas.id}/review`)
      .set('Authorization', `Bearer ${ownerToken}`)
      .send({ outcome: 'UNAUTHORIZED' });
    expect(twice.status).toBe(409);

    const notOk = await request(server)
      .post(`/v1/cash/no-pin/${over.id}/review`)
      .set('Authorization', `Bearer ${managerToken}`)
      .send({ outcome: 'UNAUTHORIZED', note: 'No avisó' });
    expect((notOk.body as NoPinItem).state).toBe('UNAUTHORIZED');
    expect(
      await prisma.auditLog.count({
        where: {
          action: 'cash.movement_reviewed',
          data: { path: ['movementId'], equals: over.id },
        },
      }),
    ).toBe(1);

    const pending = await list(ownerToken);
    expect((pending.body as Page).items.some((i) => i.id === gas.id)).toBe(
      false,
    );
    const all = await list(ownerToken, '?status=all');
    expect((all.body as Page).items.find((i) => i.id === gas.id)?.state).toBe(
      'REVIEWED',
    );

    // The drawer counts every movement, reviewed or not: 1,000 + 500 − 600
    // − 300 − 2,000 − 200 − 1,200 − 100 = −2,900 → counted 0 is flagged.
    const detail = await request(server)
      .get(`/v1/shifts/${shiftId}`)
      .set('Authorization', `Bearer ${ownerToken}`);
    expect((detail.body as Detail).cash.expectedCents).toBe(
      100000 + 50000 - 440000,
    );
    expect((detail.body as Detail).movements.every((m) => m.noPin)).toBe(true);
  });
});
