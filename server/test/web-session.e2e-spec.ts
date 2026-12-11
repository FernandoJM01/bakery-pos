import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { PrismaClient, Role } from '@prisma/client';
import type { Server } from 'http';
import request from 'supertest';
import { v7 as uuidv7 } from 'uuid';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/app.setup';
import { ClockService } from '../src/common/clock.service';
import { hashPassword, hashPin } from '../src/common/crypto';
import { validateResponseAgainstContract } from './contract-validator';

interface WebSessionBody {
  accessToken: string;
  sessionExpiresAt: string;
  remember: boolean;
  refreshToken?: string;
  me: { staff: { email: string } };
  code?: string;
}

const CLIENT = { 'X-Requested-With': 'BakeryPOS' };

/** The bp_session Set-Cookie line, if any. */
function sessionCookie(res: request.Response): string | undefined {
  const raw = res.headers['set-cookie'] as unknown as string[] | undefined;
  return raw?.find((c) => c.startsWith('bp_session='));
}

/** "bp_session=value" for a Cookie request header. */
function cookiePair(setCookie: string): string {
  return setCookie.split(';')[0];
}

describe('Back office cookie sessions (e2e)', () => {
  let app: INestApplication;
  let server: Server;
  let clock: ClockService;
  const prisma = new PrismaClient();
  const email = 'web-session-e2e@bakery.local';
  const password = 'WebSessionPass123!';

  beforeAll(async () => {
    const passwordHash = await hashPassword(password);
    const { pinHash, offlinePinVerifier } = await hashPin('5173');
    await prisma.staff.upsert({
      where: { email },
      update: {
        passwordHash,
        isActive: true,
        failedPasswordAttempts: 0,
        passwordFailureWindowStart: null,
        passwordLockedUntil: null,
      },
      create: {
        id: uuidv7(),
        fullName: 'Web Session Owner',
        displayName: 'Web',
        role: Role.OWNER,
        email,
        passwordHash,
        pinHash,
        offlinePinVerifier,
        pinUpdatedAt: new Date(),
        isActive: true,
      },
    });
    const moduleFixture = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleFixture.createNestApplication();
    configureApp(app);
    await app.init();
    server = app.getHttpServer() as Server;
    clock = app.get(ClockService);
  });

  afterEach(() => clock.setNow(null));

  afterAll(async () => {
    await app?.close();
    await prisma.$disconnect();
  });

  const login = (
    remember?: boolean,
    headers: Record<string, string> = CLIENT,
  ) =>
    request(server)
      .post('/v1/auth/web/login')
      .set(headers)
      .send({
        email,
        password,
        ...(remember === undefined ? {} : { remember }),
      });

  const refresh = (cookie?: string) => {
    const r = request(server).post('/v1/auth/web/refresh').set(CLIENT);
    return cookie ? r.set('Cookie', cookie) : r;
  };

  function expectContract(path: string, res: request.Response): void {
    const result = validateResponseAgainstContract({
      path,
      method: 'POST',
      status: res.status,
      body: res.body,
    });
    expect(result.errors ?? []).toEqual([]);
  }

  it('refuses cookie requests without the X-Requested-With header', async () => {
    const res = await login(false, {});
    expect(res.status).toBe(403);
    expect((res.body as WebSessionBody).code).toBe('AUTH_CLIENT_REQUIRED');
    expect(sessionCookie(res)).toBeUndefined();
    expect((await request(server).post('/v1/auth/web/refresh')).status).toBe(
      403,
    );
    expect((await request(server).post('/v1/auth/web/logout')).status).toBe(
      403,
    );
  });

  it('keeps the refresh token in an HttpOnly cookie that ends with the browser', async () => {
    const res = await login(false);
    expect(res.status).toBe(200);
    expectContract('/v1/auth/web/login', res);
    const body = res.body as WebSessionBody;
    expect(body.refreshToken).toBeUndefined();
    expect(body.remember).toBe(false);
    expect(body.me.staff.email).toBe(email);

    const cookie = sessionCookie(res)!;
    expect(cookie).toMatch(/HttpOnly/);
    expect(cookie).toMatch(/SameSite=Strict/);
    expect(cookie).toMatch(/Path=\/v1\/auth\/web/);
    expect(cookie).not.toMatch(/Expires=/);

    // The access token works like any other.
    const me = await request(server)
      .get('/v1/me')
      .set('Authorization', `Bearer ${body.accessToken}`);
    expect(me.status).toBe(200);
  });

  it('"Mantener sesión iniciada" keeps the cookie and the session for 7 days', async () => {
    const res = await login(true);
    expect(res.status).toBe(200);
    const body = res.body as WebSessionBody;
    expect(body.remember).toBe(true);
    const days =
      (new Date(body.sessionExpiresAt).getTime() - Date.now()) / 86_400_000;
    expect(days).toBeGreaterThan(6.9);
    expect(days).toBeLessThanOrEqual(7);
    const expires = /Expires=([^;]+)/.exec(sessionCookie(res)!)![1];
    expect(
      Math.abs(
        new Date(expires).getTime() - new Date(body.sessionExpiresAt).getTime(),
      ),
    ).toBeLessThan(1000);

    // Three days later, after closing the browser: still signed in.
    clock.setNow(new Date(Date.now() + 3 * 86_400_000));
    const again = await refresh(cookiePair(sessionCookie(res)!));
    expect(again.status).toBe(200);
    expect((again.body as WebSessionBody).remember).toBe(true);
  });

  it('a reload gets a new access token and a rotated cookie; reusing the old one ends the session', async () => {
    const first = await login(false);
    const old = cookiePair(sessionCookie(first)!);

    const res = await refresh(old);
    expect(res.status).toBe(200);
    expectContract('/v1/auth/web/refresh', res);
    expect((res.body as WebSessionBody).me.staff.email).toBe(email);
    const rotated = cookiePair(sessionCookie(res)!);
    expect(rotated).not.toBe(old);

    const reused = await refresh(old);
    expect(reused.status).toBe(401);
    expect(sessionCookie(reused)).toMatch(/bp_session=;/);
    // The whole session is gone, so the newer cookie fails too.
    expect((await refresh(rotated)).status).toBe(401);
  });

  it('without a cookie a reload stays signed out', async () => {
    const res = await refresh();
    expect(res.status).toBe(401);
    expectContract('/v1/auth/web/refresh', res);
  });

  it('a session that is not remembered ends after 45 minutes without a refresh', async () => {
    const cookie = cookiePair(sessionCookie(await login(false))!);
    clock.setNow(new Date(Date.now() + 44 * 60_000));
    const ok = await refresh(cookie);
    expect(ok.status).toBe(200);

    const next = cookiePair(sessionCookie(ok)!);
    clock.setNow(new Date(Date.now() + (44 + 46) * 60_000));
    const idle = await refresh(next);
    expect(idle.status).toBe(401);
    const audit = await prisma.auditLog.findFirst({
      where: {
        action: 'auth.logout',
        data: { path: ['reason'], equals: 'idle' },
      },
      orderBy: { occurredAt: 'desc' },
    });
    expect(audit).not.toBeNull();
  });

  it('signing out revokes the session and clears the cookie, and never fails', async () => {
    const cookie = cookiePair(sessionCookie(await login(false))!);
    const out = await request(server)
      .post('/v1/auth/web/logout')
      .set(CLIENT)
      .set('Cookie', cookie);
    expect(out.status).toBe(204);
    expect(sessionCookie(out)).toMatch(/bp_session=;/);
    expect((await refresh(cookie)).status).toBe(401);

    const noCookie = await request(server)
      .post('/v1/auth/web/logout')
      .set(CLIENT);
    expect(noCookie.status).toBe(204);
  });

  it('the till refresh endpoint still answers with the token pair only', async () => {
    const res = await request(server)
      .post('/v1/auth/password-login')
      .send({ email, password });
    const pair = await request(server)
      .post('/v1/auth/refresh')
      .send({
        refreshToken: (res.body as { refreshToken: string }).refreshToken,
      });
    expect(pair.status).toBe(200);
    expect(Object.keys(pair.body as object).sort()).toEqual([
      'accessToken',
      'accessTokenExpiresAt',
      'refreshToken',
      'refreshTokenExpiresAt',
    ]);
  });
});
