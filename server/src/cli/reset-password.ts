/**
 * Sets a new back office password for someone who can no longer sign in
 * (a mistyped change, a forgotten password). Run it on the server, in a
 * terminal, by the person who will use the password: it is typed twice,
 * never shown, never logged.
 *
 *   docker exec -it bakery-pos-server-1 node dist/cli/reset-password.js
 *
 * It also lifts a lockout from failed attempts and closes the person's
 * open sessions. The PIN is left as it is.
 */
import { PrismaClient } from '@prisma/client';
import { v7 as uuidv7 } from 'uuid';
import { hashPassword } from '../common/crypto';

function prompt(question: string, hidden: boolean): Promise<string> {
  process.stdout.write(question);
  return new Promise((resolve) => {
    let input = '';
    const tty = process.stdin.isTTY;
    if (hidden && tty) process.stdin.setRawMode(true);
    process.stdin.resume();
    const onData = (chunk: Buffer) => {
      for (const c of chunk.toString()) {
        if (c === '\r' || c === '\n') {
          if (hidden && tty) process.stdin.setRawMode(false);
          process.stdin.removeListener('data', onData);
          process.stdin.pause();
          if (hidden && tty) process.stdout.write('\n');
          resolve(input.trim());
          return;
        } else if (c === '\u0003') {
          if (hidden && tty) process.stdin.setRawMode(false);
          process.exit(130);
        } else if (c === '\u0008' || c === '\x7f') {
          input = input.slice(0, -1);
        } else if (c >= ' ') {
          input += c;
          if (!hidden && tty) process.stdout.write(c);
        }
      }
    };
    process.stdin.on('data', onData);
  });
}

async function main() {
  const prisma = new PrismaClient();
  try {
    console.log('=== Nueva contraseña de Administración ===');
    const email = (await prompt('Correo: ', false)).toLowerCase();
    if (process.stdin.isTTY) process.stdout.write('\n');
    const staff = await prisma.staff.findFirst({
      where: { email: { equals: email, mode: 'insensitive' }, isActive: true },
    });
    if (!staff) throw new Error(`No hay nadie activo con el correo ${email}.`);

    const password = await prompt(
      'Nueva contraseña (mínimo 10, no se ve): ',
      true,
    );
    if (password.length < 10) {
      throw new Error('La contraseña debe tener al menos 10 caracteres.');
    }
    const again = await prompt('Escríbela otra vez: ', true);
    if (again !== password) {
      throw new Error('Las dos no coinciden; no cambié nada.');
    }

    const passwordHash = await hashPassword(password);
    const now = new Date();
    await prisma.$transaction([
      prisma.staff.update({
        where: { id: staff.id },
        data: {
          passwordHash,
          failedPasswordAttempts: 0,
          passwordFailureWindowStart: null,
          passwordLockedUntil: null,
        },
      }),
      prisma.authSession.updateMany({
        where: { staffId: staff.id, revokedAt: null },
        data: { revokedAt: now },
      }),
      prisma.auditLog.create({
        data: {
          id: uuidv7(),
          action: 'staff.password_reset',
          entityType: 'staff',
          entityId: staff.id,
          data: { via: 'cli' },
        },
      }),
    ]);
    // Prints nothing secret.
    console.log(`\nListo: ${staff.displayName} ya puede entrar con la nueva.`);
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((err: unknown) => {
  const message = err instanceof Error ? err.message : String(err);
  console.error(`\nError: ${message}`);
  process.exit(1);
});
