/**
 * Loads a bakery's price list (catalog/precios-cliente.json) into the
 * catalog: one product per line, sold by the piece ("Pieza") at the listed
 * price, IVA 0%. Safe to run again: a product already there (same name in
 * the same category, accents and case aside) gets its Pieza price updated
 * instead of a copy.
 *
 *   node dist/cli/load-catalog.js                 # only says what it would do
 *   node dist/cli/load-catalog.js --confirm       # does it
 *   node dist/cli/load-catalog.js --confirm --hide-others
 *   node dist/cli/load-catalog.js --file otra-lista.json
 *
 * `--hide-others` turns off (never deletes) every active product that is not
 * on the list, so the tills show exactly the list; turning one back on is a
 * switch in the back office. Tills pick the changes up on their next sync.
 */
import { NestFactory } from '@nestjs/core';
import { Prisma, PrismaClient, Role } from '@prisma/client';
import { existsSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { v7 as uuidv7 } from 'uuid';
import { AppModule } from '../app.module';
import { PERMISSION_KEYS } from '../common/permissions';
import { PhotosService } from '../photos/photos.service';
import {
  CatalogList,
  listProblems,
  photoKey,
  priceCents,
  sameName,
} from './catalog-list';

const PIECE = 'Pieza';

function arg(name: string): string | undefined {
  const i = process.argv.indexOf(name);
  return i >= 0 ? process.argv[i + 1] : undefined;
}

async function main(): Promise<void> {
  const confirm = process.argv.includes('--confirm');
  const hideOthers = process.argv.includes('--hide-others');
  const file = resolve(arg('--file') ?? 'catalog/precios-cliente.json');
  const list = JSON.parse(readFileSync(file, 'utf8')) as CatalogList;
  const problems = listProblems(list);
  if (problems.length > 0) {
    console.error(`The list ${file} cannot be loaded:`);
    for (const p of problems) console.error(`  - ${p}`);
    process.exitCode = 1;
    return;
  }

  const prisma = new PrismaClient();
  const log: string[] = [];
  const counts = { created: 0, repriced: 0, same: 0, hidden: 0 };
  try {
    await prisma.$transaction(
      async (tx) => {
        const iva0 = await tx.taxRate.findFirst({
          where: { kind: 'IVA', rateBp: 0, isActive: true },
        });
        if (!iva0) throw new Error('There is no active IVA 0% rate.');
        const categories = await tx.category.findMany({
          orderBy: [{ isActive: 'desc' }, { createdAt: 'asc' }],
        });
        const onList = new Set<string>();
        const maxSort = await tx.category.aggregate({
          _max: { sortOrder: true },
        });
        let nextCategorySort = (maxSort._max.sortOrder ?? -1) + 1;

        for (const c of list.categories) {
          let category = categories.find(
            (x) => sameName(x.name) === sameName(c.name),
          );
          if (!category) {
            category = await tx.category.create({
              data: {
                id: uuidv7(),
                name: c.name.trim(),
                color: c.color ?? null,
                sortOrder: nextCategorySort++,
              },
            });
            log.push(`+ category ${category.name}`);
          } else if (!category.isActive) {
            await tx.category.update({
              where: { id: category.id },
              data: { isActive: true },
            });
            log.push(`~ category ${category.name} turned back on`);
          }
          const products = await tx.product.findMany({
            where: { categoryId: category.id },
            include: { variants: true },
            orderBy: [{ isActive: 'desc' }, { createdAt: 'asc' }],
          });

          for (const [i, p] of c.products.entries()) {
            const cents = priceCents(p.price)!;
            const found = products.find(
              (x) => sameName(x.name) === sameName(p.name),
            );
            if (!found) {
              const productId = uuidv7();
              await tx.product.create({
                data: {
                  id: productId,
                  categoryId: category.id,
                  name: p.name.trim(),
                  unit: 'PIECE',
                  ivaRateId: iva0.id,
                  sortOrder: i,
                  variants: {
                    create: { id: uuidv7(), name: PIECE, priceCents: cents },
                  },
                },
              });
              onList.add(productId);
              counts.created++;
              log.push(`+ ${c.name} · ${p.name} $${p.price}`);
              continue;
            }
            onList.add(found.id);
            const piece = found.variants.find(
              (v) => sameName(v.name) === sameName(PIECE),
            );
            const others = found.variants.filter(
              (v) => v !== piece && v.isActive,
            );
            if (
              piece &&
              piece.priceCents === cents &&
              piece.isActive &&
              found.isActive &&
              (others.length === 0 || !hideOthers)
            ) {
              counts.same++;
              continue;
            }
            if (!piece && !hideOthers) {
              log.push(
                `? ${c.name} · ${p.name} is already there with other variants (${found.variants
                  .map((v) => v.name)
                  .join(
                    ', ',
                  )}); left as it is. --hide-others replaces them with Pieza $${p.price}.`,
              );
              counts.same++;
              continue;
            }
            if (piece) {
              await tx.productVariant.update({
                where: { id: piece.id },
                data: { priceCents: cents, isActive: true },
              });
            } else {
              await tx.productVariant.create({
                data: {
                  id: uuidv7(),
                  productId: found.id,
                  name: PIECE,
                  priceCents: cents,
                  sortOrder: 0,
                },
              });
            }
            if (hideOthers && others.length > 0) {
              await tx.productVariant.updateMany({
                where: { id: { in: others.map((v) => v.id) } },
                data: { isActive: false },
              });
            }
            if (!found.isActive) {
              await tx.product.update({
                where: { id: found.id },
                data: { isActive: true },
              });
            }
            counts.repriced++;
            const was = piece
              ? ` (was $${(piece.priceCents / 100).toFixed(2)})`
              : '';
            log.push(`~ ${c.name} · ${p.name} $${p.price}${was}`);
          }
        }

        if (hideOthers) {
          const rest = await tx.product.findMany({
            where: { isActive: true, id: { notIn: [...onList] } },
            select: { id: true, name: true },
          });
          if (rest.length > 0) {
            await tx.product.updateMany({
              where: { id: { in: rest.map((r) => r.id) } },
              data: { isActive: false },
            });
          }
          counts.hidden = rest.length;
          for (const r of rest) log.push(`- turned off ${r.name}`);
        }

        if (!confirm) throw new DryRun();
      },
      { timeout: 60_000 },
    );
  } catch (e) {
    if (!(e instanceof DryRun)) throw e;
  } finally {
    await prisma.$disconnect();
  }

  for (const line of log) console.log(line);
  console.log(
    `${confirm ? 'Done' : 'Would do (nothing written; add --confirm)'}: ${counts.created} new, ${counts.repriced} updated, ${counts.same} already right${hideOthers ? `, ${counts.hidden} turned off` : ''}.`,
  );

  const photoDir = resolve(arg('--photos') ?? 'catalog/fotos');
  if (confirm && existsSync(photoDir)) {
    await addPhotos(list, photoDir, process.argv.includes('--replace-photos'));
  }
}

/**
 * Gives each product on the list its photo from [dir], named after the
 * product (photoKey: "Cuerno ajonjolí" → cuerno-ajonjoli.jpg). Products that
 * already have a photo keep it unless [replace].
 */
async function addPhotos(list: CatalogList, dir: string, replace: boolean) {
  const prisma = new PrismaClient();
  const app = await NestFactory.createApplicationContext(AppModule, {
    logger: ['error', 'warn'],
  });
  let added = 0;
  const missing: string[] = [];
  try {
    const owner = await prisma.staff.findFirst({
      where: { role: Role.OWNER, isActive: true },
    });
    if (!owner) throw new Error('No owner yet: create one first.');
    const user = {
      staffId: owner.id,
      sessionId: uuidv7(),
      deviceId: null,
      role: Role.OWNER,
      branchIds: [],
      permissions: [...PERMISSION_KEYS],
    };
    const photos = app.get(PhotosService);
    const products = await prisma.product.findMany({
      where: { isActive: true },
      include: { category: true },
    });
    for (const c of list.categories) {
      for (const p of c.products) {
        const product = products.find(
          (x) =>
            sameName(x.name) === sameName(p.name) &&
            sameName(x.category.name) === sameName(c.name),
        );
        if (!product || (product.photoId && !replace)) continue;
        const file = ['jpg', 'jpeg', 'png', 'webp']
          .map((ext) => join(dir, `${photoKey(p.name)}.${ext}`))
          .find((f) => existsSync(f));
        if (!file) {
          missing.push(p.name);
          continue;
        }
        const buffer = readFileSync(file);
        const up = await photos.upload(user, {
          buffer,
          size: buffer.length,
          originalname: file,
          mimetype: 'application/octet-stream',
        } as Express.Multer.File);
        await prisma.product.update({
          where: { id: product.id },
          data: { photoId: up.id },
        });
        added++;
      }
    }
  } finally {
    await app.close();
    await prisma.$disconnect();
  }
  console.log(`Photos added: ${added}.`);
  if (missing.length > 0) {
    console.log(`No photo file for: ${missing.join(', ')}.`);
  }
}

class DryRun extends Error {}

main().catch((e: unknown) => {
  console.error(
    e instanceof Prisma.PrismaClientKnownRequestError ? e.message : e,
  );
  process.exitCode = 1;
});
