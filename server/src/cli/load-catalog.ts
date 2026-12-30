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
  ListProduct,
  ListVariant,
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
            if (p.variants) {
              onList.add(
                await loadFlavors(tx, {
                  categoryId: category.id,
                  categoryName: c.name,
                  product: p,
                  sortOrder: i,
                  ivaRateId: iva0.id,
                  products,
                  hideOthers,
                  log,
                  counts,
                }),
              );
              continue;
            }
            const cents = priceCents(p.price!)!;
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
                  packSize: p.packSize ?? null,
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

type Tx = Prisma.TransactionClient;
type FoundProduct = Prisma.ProductGetPayload<{ include: { variants: true } }>;

/**
 * A product with flavors (or sizes…): one product, one variant per flavor.
 * When the flavors were products of their own ("Concha vainilla", "Concha
 * chocolate"), the first one becomes the product and the others' piece moves
 * onto it as a variant, so every sale, stock count and oven batch they had
 * stays with it; the emptied products are turned off, never deleted.
 */
async function loadFlavors(
  tx: Tx,
  a: {
    categoryId: string;
    categoryName: string;
    product: ListProduct;
    sortOrder: number;
    ivaRateId: string;
    products: FoundProduct[];
    hideOthers: boolean;
    log: string[];
    counts: { created: number; repriced: number; same: number };
  },
): Promise<string> {
  const p = a.product;
  const label = `${a.categoryName} · ${p.name}`;
  const byName = (name: string) =>
    a.products.find((x) => sameName(x.name) === sameName(name));
  // Looked up before anything is renamed.
  const wasOf = new Map(
    p.variants!.map((v) => [v, v.was ? byName(v.was) : undefined]),
  );
  const was = (v: ListVariant) => wasOf.get(v);

  let target = byName(p.name);
  // A turned-off product with the same name loses to the flavors on sale.
  if (target && !target.isActive && p.variants!.some((v) => was(v)?.isActive)) {
    target = undefined;
  }
  let changed = false;
  if (!target) {
    const first = p.variants!.map(was).find((x) => x);
    if (first) {
      await tx.product.update({
        where: { id: first.id },
        data: { name: p.name.trim(), optionKind: p.optionKind ?? 'FLAVOR' },
      });
      a.log.push(`~ ${label}: was ${first.name}`);
      first.name = p.name.trim();
      target = first;
      changed = true;
    }
  }
  if (!target) {
    const id = uuidv7();
    await tx.product.create({
      data: {
        id,
        categoryId: a.categoryId,
        name: p.name.trim(),
        unit: 'PIECE',
        optionKind: p.optionKind ?? 'FLAVOR',
        ivaRateId: a.ivaRateId,
        sortOrder: a.sortOrder,
        variants: {
          create: p.variants!.map((v, i) => ({
            id: uuidv7(),
            name: v.name.trim(),
            priceCents: priceCents(v.price)!,
            sortOrder: i,
          })),
        },
      },
    });
    a.counts.created++;
    a.log.push(
      `+ ${label} (${p.variants!.map((v) => `${v.name} $${v.price}`).join(', ')})`,
    );
    return id;
  }
  if (!target.isActive || target.optionKind !== (p.optionKind ?? 'FLAVOR')) {
    await tx.product.update({
      where: { id: target.id },
      data: { isActive: true, optionKind: p.optionKind ?? 'FLAVOR' },
    });
    changed = true;
  }

  const kept: string[] = [];
  for (const [i, v] of p.variants!.entries()) {
    const cents = priceCents(v.price)!;
    const own = target.variants.find(
      (x) => !kept.includes(x.id) && sameName(x.name) === sameName(v.name),
    );
    if (own) {
      kept.push(own.id);
      if (own.priceCents !== cents || !own.isActive || own.sortOrder !== i) {
        await tx.productVariant.update({
          where: { id: own.id },
          data: { priceCents: cents, isActive: true, sortOrder: i },
        });
        changed = true;
      }
      continue;
    }
    const from = was(v);
    // The piece of the product this flavor used to be: the target's own
    // when the target was that product, another product's otherwise.
    const piece = from?.variants.find(
      (x) =>
        !kept.includes(x.id) &&
        x.isActive &&
        (from.variants.filter((y) => y.isActive).length === 1 ||
          sameName(x.name) === sameName(PIECE)),
    );
    if (from && piece) {
      await tx.productVariant.update({
        where: { id: piece.id },
        data: {
          productId: target.id,
          name: v.name.trim(),
          priceCents: cents,
          isActive: true,
          sortOrder: i,
          photoId: piece.photoId ?? (from !== target ? from.photoId : null),
        },
      });
      kept.push(piece.id);
      if (from !== target) {
        from.variants = from.variants.filter((x) => x.id !== piece.id);
        if (!from.variants.some((x) => x.isActive)) {
          await tx.product.update({
            where: { id: from.id },
            data: { isActive: false },
          });
          from.isActive = false;
        }
        target.variants.push(piece);
        a.log.push(`~ ${label}: ${from.name} joined as ${v.name}`);
      } else {
        a.log.push(`~ ${label}: ${piece.name} is now ${v.name}`);
      }
      changed = true;
      continue;
    }
    const created = await tx.productVariant.create({
      data: {
        id: uuidv7(),
        productId: target.id,
        name: v.name.trim(),
        priceCents: cents,
        sortOrder: i,
      },
    });
    kept.push(created.id);
    a.log.push(`+ ${label} ${v.name} $${v.price}`);
    changed = true;
  }
  if (a.hideOthers) {
    const others = target.variants.filter(
      (x) => x.isActive && !kept.includes(x.id),
    );
    if (others.length > 0) {
      await tx.productVariant.updateMany({
        where: { id: { in: others.map((x) => x.id) } },
        data: { isActive: false },
      });
      changed = true;
    }
  }
  if (changed) a.counts.repriced++;
  else a.counts.same++;
  return target.id;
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
