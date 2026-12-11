/**
 * Fills an EMPTY test server with example data so every screen has
 * something to show: catalog with photos, four weeks of sales, shifts and
 * Z reports, production and waste, customers, orders and oven tickets.
 *
 *   node dist/cli/seed-demo.js --confirm [--photos <folder>] [--days 28]
 *   node dist/cli/seed-demo.js --photos-only <folder>
 *   node dist/cli/seed-demo.js --refresh-catalog [--photos <folder>]
 *   node dist/cli/seed-demo.js --top-up
 *
 * Till records go through the same sync code a real till uses, through a
 * demo till that is revoked when the run ends. It refuses to run when the
 * database already has sales or products, so it never mixes with real data.
 * Photos are optional: files named after each product's `photo` key
 * (concha-vainilla.jpg, bolillo.png, ...) in the folder given;
 * `--photos-only` adds them later to example products and flavors that have
 * none.
 * `--refresh-catalog` updates an older example catalog in place (conchas as
 * one product with flavors, drinks hidden, newer products added).
 */
import { NestFactory } from '@nestjs/core';
import {
  CashMovementKind,
  Device,
  PaymentMethod,
  PrismaClient,
  Role,
} from '@prisma/client';
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { v7 as uuidv7 } from 'uuid';
import { AppModule } from '../app.module';
import type { AuthenticatedUser } from '../auth/interfaces/auth.interface';
import { splitTax } from '../catalog/tax-split';
import { PERMISSION_KEYS } from '../common/permissions';
import { folioPrefixFor } from '../devices/devices.service';
import { OrdersService } from '../orders/orders.service';
import { ovenFee } from '../oven/fee';
import { OvenService } from '../oven/oven.service';
import { PhotosService } from '../photos/photos.service';
import { SALE_SETTINGS } from '../sales/sale-settings';
import { folioFor } from '../sales/sale-sync.service';
import { computeSaleTotals } from '../sales/sale-totals';
import { closeResult } from '../shifts/cash-totals';
import { DENOMINATIONS } from '../shifts/dto/shift-sync.dto';
import { SyncPushService } from '../sync/sync-push.service';

const IVA0 = '019a1e00-0000-7000-8000-000000000001';
const IVA16 = '019a1e00-0000-7000-8000-000000000002';
const IEPS8 = '019a1e00-0000-7000-8000-000000000003';
/** Mexico City has kept UTC-6 all year since 2022. */
const UTC_OFFSET_HOURS = 6;

type Kind = 'dulce' | 'salado' | 'pastel' | 'galleta' | 'temporada';
interface V {
  name: string;
  /** A flavor or filling's own photo key. */
  photo?: string;
  price: number;
  cost: number;
  tray?: number;
  /** Relative popularity, roughly pieces sold per day at the busier branch. */
  daily: number;
  /** How many a customer usually takes. */
  qty: [number, number];
}
interface P {
  name: string;
  kind: Kind;
  /** What the variants are, when they are flavors or fillings (M10). */
  optionKind?: 'FLAVOR' | 'FILLING' | 'SIZE' | 'PRESENTATION';
  photo: string;
  description: string;
  variants: V[];
}

const CATEGORIES: { kind: Kind; name: string; color: string }[] = [
  { kind: 'dulce', name: 'Pan dulce', color: '#C2410C' },
  { kind: 'salado', name: 'Pan salado', color: '#B45309' },
  { kind: 'pastel', name: 'Pasteles y pays', color: '#BE185D' },
  { kind: 'galleta', name: 'Galletas', color: '#7C3AED' },
  { kind: 'temporada', name: 'Temporada', color: '#15803D' },
];

const pz = (
  price: number,
  cost: number,
  daily: number,
  qty: [number, number],
  tray?: number,
): V[] => [{ name: 'Pieza', price, cost, daily, qty, tray }];

/** Added later to the example catalog; --refresh-catalog adds them too. */
const EXTRA_PRODUCTS: P[] = [
  {
    name: 'Churro relleno',
    kind: 'dulce',
    optionKind: 'FILLING',
    photo: 'churro',
    description: 'Churro recién hecho, relleno al momento.',
    variants: [
      {
        name: 'Cajeta',
        price: 2200,
        cost: 600,
        daily: 18,
        qty: [1, 4],
        tray: 30,
      },
      {
        name: 'Chocolate',
        price: 2200,
        cost: 620,
        daily: 15,
        qty: [1, 4],
        tray: 30,
      },
      {
        name: 'Lechera',
        price: 2200,
        cost: 610,
        daily: 12,
        qty: [1, 4],
        tray: 30,
      },
    ],
  },
  {
    name: 'Beso',
    kind: 'dulce',
    photo: 'beso',
    description: 'Dos mitades unidas con mermelada y cubiertas de coco.',
    variants: pz(1800, 520, 20, [1, 4], 20),
  },
  {
    name: 'Ojo de buey',
    kind: 'dulce',
    photo: 'ojo-de-buey',
    description: 'Panqué con anillo de hojaldre.',
    variants: pz(2000, 600, 14, [1, 3], 16),
  },
  {
    name: 'Bisquet',
    kind: 'salado',
    photo: 'bisquet',
    description: 'Con mantequilla; se sirve con mermelada.',
    variants: pz(1600, 450, 22, [1, 4], 24),
  },
  {
    name: 'Pan de elote',
    kind: 'pastel',
    photo: 'pan-elote',
    description: 'Húmedo, de elote dulce.',
    variants: [
      { name: 'Rebanada', price: 3500, cost: 1000, daily: 10, qty: [1, 2] },
      { name: 'Entero', price: 22000, cost: 6500, daily: 1, qty: [1, 1] },
    ],
  },
];

const PRODUCTS: P[] = [
  {
    name: 'Concha',
    kind: 'dulce',
    optionKind: 'FLAVOR',
    photo: 'concha-vainilla',
    description: 'Pan suave con costra de azúcar. Se elige el sabor.',
    variants: [
      {
        name: 'Vainilla',
        photo: 'concha-vainilla',
        price: 1500,
        cost: 450,
        daily: 70,
        qty: [1, 6],
        tray: 20,
      },
      {
        name: 'Chocolate',
        photo: 'concha-chocolate',
        price: 1500,
        cost: 470,
        daily: 55,
        qty: [1, 6],
        tray: 20,
      },
      {
        name: 'Fresa',
        photo: 'concha-fresa',
        price: 1500,
        cost: 460,
        daily: 25,
        qty: [1, 4],
        tray: 20,
      },
    ],
  },
  {
    name: 'Cuernito',
    kind: 'dulce',
    photo: 'cuernito',
    description: 'Hojaldre de mantequilla en forma de media luna.',
    variants: pz(1800, 600, 45, [1, 4], 24),
  },
  {
    name: 'Oreja',
    kind: 'dulce',
    photo: 'oreja',
    description: 'Hojaldre caramelizado.',
    variants: pz(1400, 380, 30, [1, 4], 30),
  },
  {
    name: 'Dona glaseada',
    kind: 'dulce',
    photo: 'dona',
    description: 'Dona esponjosa con glaseado.',
    variants: pz(1600, 420, 40, [1, 6], 24),
  },
  {
    name: 'Rol de canela',
    kind: 'dulce',
    photo: 'rol-canela',
    description: 'Masa de mantequilla con canela y glaseado de queso.',
    variants: pz(2800, 900, 25, [1, 3], 16),
  },
  {
    name: 'Mantecada',
    kind: 'dulce',
    photo: 'mantecada',
    description: 'Panquecito de mantequilla en capacillo rojo.',
    variants: pz(1200, 330, 30, [1, 6], 24),
  },
  {
    name: 'Polvorón',
    kind: 'dulce',
    photo: 'polvoron',
    description: 'Galleta de manteca que se deshace en la boca.',
    variants: pz(1000, 250, 25, [1, 6], 30),
  },
  {
    name: 'Empanada de piña',
    kind: 'dulce',
    photo: 'empanada-pina',
    description: 'Pasta hojaldrada rellena de piña.',
    variants: pz(1500, 450, 20, [1, 4], 24),
  },
  {
    name: 'Garibaldi',
    kind: 'dulce',
    photo: 'garibaldi',
    description: 'Panqué con mermelada y grageas blancas.',
    variants: pz(1600, 480, 18, [1, 4], 24),
  },
  {
    name: 'Bolillo',
    kind: 'salado',
    photo: 'bolillo',
    description: 'El de todos los días, crujiente por fuera.',
    variants: pz(300, 90, 260, [4, 12], 40),
  },
  {
    name: 'Telera',
    kind: 'salado',
    photo: 'telera',
    description: 'Pan plano para tortas.',
    variants: pz(400, 120, 120, [2, 10], 40),
  },
  {
    name: 'Baguette',
    kind: 'salado',
    photo: 'baguette',
    description: 'Masa madre, horneada dos veces al día.',
    variants: pz(3500, 1100, 22, [1, 2], 12),
  },
  {
    name: 'Chapata',
    kind: 'salado',
    photo: 'chapata',
    description: 'Miga abierta y corteza delgada.',
    variants: pz(2800, 850, 18, [1, 3], 16),
  },
  {
    name: 'Pan de caja integral',
    kind: 'salado',
    photo: 'pan-integral',
    description: 'Rebanado, con harina integral y semillas.',
    variants: pz(6500, 2200, 10, [1, 1]),
  },
  {
    name: 'Pan de centeno',
    kind: 'salado',
    photo: 'pan-centeno',
    description: 'Hogaza de centeno con alcaravea.',
    variants: pz(7500, 2600, 6, [1, 1]),
  },
  {
    name: 'Pastel tres leches',
    kind: 'pastel',
    photo: 'tres-leches',
    description: 'Bizcocho bañado en tres leches con crema batida.',
    variants: [
      { name: 'Rebanada', price: 4500, cost: 1400, daily: 20, qty: [1, 3] },
      {
        name: 'Entero (12 porciones)',
        price: 42000,
        cost: 14000,
        daily: 2,
        qty: [1, 1],
      },
    ],
  },
  {
    name: 'Pastel de chocolate',
    kind: 'pastel',
    photo: 'pastel-chocolate',
    description: 'Tres capas de chocolate semiamargo.',
    variants: [
      { name: 'Rebanada', price: 4800, cost: 1500, daily: 16, qty: [1, 2] },
      {
        name: 'Entero (12 porciones)',
        price: 46000,
        cost: 15500,
        daily: 1.5,
        qty: [1, 1],
      },
    ],
  },
  {
    name: 'Cheesecake de frutos rojos',
    kind: 'pastel',
    photo: 'cheesecake',
    description: 'Base de galleta y compota de frutos rojos.',
    variants: [
      { name: 'Rebanada', price: 5500, cost: 1800, daily: 10, qty: [1, 2] },
    ],
  },
  {
    name: 'Pay de queso',
    kind: 'pastel',
    photo: 'pay-queso',
    description: 'Receta de la casa, horneado lento.',
    variants: [
      { name: 'Rebanada', price: 4000, cost: 1200, daily: 12, qty: [1, 2] },
      {
        name: 'Entero (10 porciones)',
        price: 34000,
        cost: 11000,
        daily: 1,
        qty: [1, 1],
      },
    ],
  },
  {
    name: 'Galletas de mantequilla',
    kind: 'galleta',
    photo: 'galletas-mantequilla',
    description: 'Bolsa de 250 g.',
    variants: [
      { name: 'Bolsa 250 g', price: 6500, cost: 2100, daily: 8, qty: [1, 2] },
    ],
  },
  {
    name: 'Galleta con chispas',
    kind: 'galleta',
    photo: 'galleta-chispas',
    description: 'Grande, con chispas de chocolate.',
    variants: pz(2500, 700, 24, [1, 4], 24),
  },
  {
    name: 'Rosca de Reyes',
    kind: 'temporada',
    photo: 'rosca-reyes',
    description:
      'Con ate, higo y naranja cristalizada. Disponible en diciembre y enero.',
    variants: [
      {
        name: 'Chica (6 a 8)',
        price: 26000,
        cost: 8000,
        daily: 3,
        qty: [1, 1],
      },
      {
        name: 'Mediana (12 a 15)',
        price: 42000,
        cost: 13000,
        daily: 2,
        qty: [1, 1],
      },
      {
        name: 'Grande (20 a 25)',
        price: 62000,
        cost: 19000,
        daily: 1,
        qty: [1, 1],
      },
    ],
  },
  {
    name: 'Panettone',
    kind: 'temporada',
    photo: 'panettone',
    description: 'Con fruta confitada y pasas, 750 g.',
    variants: [
      { name: '750 g', price: 32000, cost: 11000, daily: 2, qty: [1, 2] },
    ],
  },
  {
    name: 'Buñuelos',
    kind: 'temporada',
    photo: 'bunuelos',
    description: 'Bolsa de 6, con piloncillo aparte.',
    variants: [
      { name: 'Bolsa de 6', price: 7500, cost: 2000, daily: 6, qty: [1, 2] },
    ],
  },
  ...EXTRA_PRODUCTS,
];

/** Same numbers every run, so two test servers look alike. */
function rng(seed: number) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const rand = rng(20261210);
const between = (lo: number, hi: number) =>
  lo + Math.floor(rand() * (hi - lo + 1));
const chance = (p: number) => rand() < p;

function arg(name: string): string | undefined {
  const i = process.argv.indexOf(name);
  return i >= 0 ? process.argv[i + 1] : undefined;
}

/** Local calendar day `offset` days from today, as YYYY-MM-DD. */
function localDate(now: Date, offset: number): string {
  const d = new Date(now.getTime() - UTC_OFFSET_HOURS * 3600_000);
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
}
/** A local time on a local date, as a UTC instant. */
function at(date: string, minutes: number): Date {
  const d = new Date(`${date}T00:00:00Z`);
  return new Date(d.getTime() + (minutes + UTC_OFFSET_HOURS * 60) * 60_000);
}
function weekday(date: string): number {
  return new Date(`${date}T12:00:00Z`).getUTCDay(); // 0 = Sunday
}

/** Bills and coins that add up to `cents`, largest first. */
function countFor(cents: number) {
  const rows: { denominationCents: number; quantity: number }[] = [];
  let left = cents;
  for (const d of DENOMINATIONS) {
    const q = Math.floor(left / d);
    if (q > 0) {
      rows.push({ denominationCents: d, quantity: q });
      left -= q * d;
    }
  }
  if (left !== 0) throw new Error(`Cannot count ${cents}`);
  return rows.length ? rows : [{ denominationCents: 50, quantity: 0 }];
}
/** What a customer hands over for a total. */
function tendered(total: number): number {
  for (const step of [2000, 5000, 10000, 20000, 50000, 100000]) {
    if (total <= step && chance(0.5)) return step;
  }
  if (chance(0.35)) return total;
  return Math.ceil(total / 5000) * 5000;
}
/** Customers come in waves: breakfast and after work. */
function saleMinute(): number {
  const r = rand();
  if (r < 0.42) return between(7 * 60, 9 * 60 + 30);
  if (r < 0.62) return between(9 * 60 + 30, 13 * 60);
  if (r < 0.75) return between(13 * 60, 17 * 60);
  return between(17 * 60, 20 * 60 + 40);
}

interface Variant {
  id: string;
  productName: string;
  name: string;
  price: number;
  ivaBp: number;
  ivaRateId: string;
  iepsBp: number;
  iepsRateId: string | null;
  kind: Kind;
  daily: number;
  qty: [number, number];
}

function skuFor(p: P, j: number): string {
  return `${p.photo.toUpperCase().slice(0, 12)}-${j + 1}`;
}

/** Bread is counted by the tray it comes out on (M20). */
function unitsFor(p: P) {
  const tray = p.variants.find((v) => v.tray)?.tray;
  return tray ? [{ name: 'Charola', pieces: tray, isDefault: true }] : [];
}

/**
 * Brings an example catalog made before flavors up to date, keeping every
 * sale: the two conchas become one Concha with Vainilla, Chocolate and Fresa;
 * the drinks are hidden (not deleted) and their standing orders take cookies;
 * the newer example products are added; bread gets its Charola unit.
 */
async function refreshCatalog(photoDir?: string) {
  const prisma = new PrismaClient();
  const app = await NestFactory.createApplicationContext(AppModule, {
    logger: ['error', 'warn'],
  });
  const done: string[] = [];
  try {
    const owner = await prisma.staff.findFirst({
      where: { role: Role.OWNER, isActive: true },
    });
    if (!owner) throw new Error('No owner yet.');
    const user = ownerUserFor(owner.id, []);
    const photos = app.get(PhotosService);
    const photo = async (key: string) =>
      photoDir ? uploadPhoto(photos, user, photoDir, key) : null;

    // Concha with flavors.
    const vainilla = await prisma.product.findFirst({
      where: { name: 'Concha de vainilla' },
      include: { variants: true },
    });
    if (vainilla) {
      const chocolate = await prisma.product.findFirst({
        where: { name: 'Concha de chocolate' },
        include: { variants: true },
      });
      await prisma.$transaction(async (tx) => {
        await tx.product.update({
          where: { id: vainilla.id },
          data: {
            name: 'Concha',
            optionKind: 'FLAVOR',
            description: 'Pan suave con costra de azúcar. Se elige el sabor.',
          },
        });
        const first = vainilla.variants[0];
        if (first) {
          await tx.productVariant.update({
            where: { id: first.id },
            data: { name: 'Vainilla', photoId: vainilla.photoId, sortOrder: 0 },
          });
        }
        for (const v of chocolate?.variants ?? []) {
          await tx.productVariant.update({
            where: { id: v.id },
            data: {
              productId: vainilla.id,
              name: 'Chocolate',
              photoId: chocolate!.photoId,
              sortOrder: 1,
            },
          });
        }
        if (chocolate) {
          await tx.product.update({
            where: { id: chocolate.id },
            data: { isActive: false, name: 'Concha de chocolate (unida)' },
          });
        }
      });
      const tray = first(vainilla.variants)?.unitsPerTray ?? 20;
      await prisma.productVariant.create({
        data: {
          id: uuidv7(),
          productId: vainilla.id,
          name: 'Fresa',
          photoId: await photo('concha-fresa'),
          sku: 'CONCHA-FRESA',
          priceCents: first(vainilla.variants)?.priceCents ?? 1500,
          costCents: 460,
          unitsPerTray: tray,
          sortOrder: 2,
        },
      });
      done.push('Concha: Vainilla, Chocolate y Fresa');
    }

    // Drinks hidden; their standing orders and pending tickets take cookies.
    const drinks = await prisma.category.findFirst({
      where: { name: 'Bebidas', isActive: true },
    });
    if (drinks) {
      const cookie = await prisma.productVariant.findFirst({
        where: { product: { name: 'Galleta con chispas' } },
        include: { product: true },
      });
      const drinkVariants = await prisma.productVariant.findMany({
        where: { product: { categoryId: drinks.id } },
        select: { id: true },
      });
      const ids = drinkVariants.map((v) => v.id);
      if (cookie) {
        const lines = await prisma.customerOrderLine.findMany({
          where: { variantId: { in: ids } },
        });
        for (const l of lines) {
          const has = await prisma.customerOrderLine.findUnique({
            where: {
              orderId_variantId: { orderId: l.orderId, variantId: cookie.id },
            },
          });
          await prisma.customerOrderLine.delete({
            where: {
              orderId_variantId: { orderId: l.orderId, variantId: l.variantId },
            },
          });
          if (has) {
            await prisma.customerOrderLine.update({
              where: {
                orderId_variantId: { orderId: l.orderId, variantId: cookie.id },
              },
              data: { quantity: has.quantity + l.quantity },
            });
          } else {
            await prisma.customerOrderLine.create({
              data: {
                orderId: l.orderId,
                variantId: cookie.id,
                quantity: l.quantity,
              },
            });
          }
        }
        await prisma.orderTicketLine.updateMany({
          where: { variantId: { in: ids }, ticket: { status: 'PENDING' } },
          data: {
            variantId: cookie.id,
            productName: cookie.product.name,
            variantName: cookie.name,
            unitPriceCents: cookie.priceCents,
            ivaRateId: cookie.product.ivaRateId,
            ivaBp: 0,
            iepsRateId: cookie.product.iepsRateId,
            iepsBp: cookie.product.iepsRateId ? 800 : 0,
          },
        });
      }
      await prisma.product.updateMany({
        where: { categoryId: drinks.id },
        data: { isActive: false },
      });
      await prisma.category.update({
        where: { id: drinks.id },
        data: { isActive: false },
      });
      done.push('Bebidas ocultas');
    }

    // Newer example products.
    const categories = new Map(
      (await prisma.category.findMany()).map((c) => [c.name, c.id]),
    );
    const last = await prisma.product.aggregate({ _max: { sortOrder: true } });
    let order = (last._max.sortOrder ?? 0) + 1;
    for (const p of EXTRA_PRODUCTS) {
      if (await prisma.product.findFirst({ where: { name: p.name } })) {
        continue;
      }
      const cat = CATEGORIES.find((c) => c.kind === p.kind)!;
      const categoryId = categories.get(cat.name);
      if (!categoryId) continue;
      const fresh = p.kind === 'dulce' || p.kind === 'salado';
      const productId = uuidv7();
      await prisma.product.create({
        data: {
          id: productId,
          categoryId,
          name: p.name,
          description: p.description,
          unit: 'PIECE',
          photoId: await photo(p.photo),
          ivaRateId: IVA0,
          sortOrder: order++,
          optionKind: p.optionKind ?? null,
          productionUnits: unitsFor(p),
          dayOldDiscountAfterDays: fresh ? 1 : null,
          dayOldDiscountBp: fresh ? 3000 : null,
          dayOldWasteAfterDays: fresh ? 2 : null,
        },
      });
      for (const [j, v] of p.variants.entries()) {
        await prisma.productVariant.create({
          data: {
            id: uuidv7(),
            productId,
            name: v.name,
            sku: skuFor(p, j),
            priceCents: v.price,
            costCents: v.cost,
            unitsPerTray: v.tray ?? null,
            sortOrder: j,
          },
        });
      }
      done.push(`Nuevo: ${p.name}`);
    }

    // Charola for bread that has trays and no units yet.
    const bare = await prisma.product.findMany({
      where: { isActive: true },
      include: { variants: true },
    });
    let units = 0;
    for (const p of bare) {
      if (Array.isArray(p.productionUnits) && p.productionUnits.length > 0) {
        continue;
      }
      const tray = p.variants.find((v) => v.unitsPerTray)?.unitsPerTray;
      if (!tray || tray < 2) continue;
      await prisma.product.update({
        where: { id: p.id },
        data: {
          productionUnits: [{ name: 'Charola', pieces: tray, isDefault: true }],
        },
      });
      units++;
    }
    if (units) done.push(`Charola en ${units} productos`);
    console.log(done.length ? done.join('\n') : 'Nothing to change.');
  } finally {
    await app.close();
    await prisma.$disconnect();
  }
}

function first<T>(xs: T[]): T | undefined {
  return xs[0];
}

/** Uploads `<key>.jpg|jpeg|png|webp` from the folder, if there is one. */
async function uploadPhoto(
  photos: PhotosService,
  user: AuthenticatedUser,
  dir: string,
  key: string,
): Promise<string | null> {
  const file = ['jpg', 'jpeg', 'png', 'webp']
    .map((ext) => join(dir, `${key}.${ext}`))
    .find((f) => existsSync(f));
  if (!file) return null;
  const buffer = readFileSync(file);
  const up = await photos.upload(user, {
    buffer,
    size: buffer.length,
    originalname: file,
    mimetype: 'application/octet-stream',
  } as Express.Multer.File);
  return up.id;
}

function ownerUserFor(ownerId: string, branchIds: string[]): AuthenticatedUser {
  return {
    staffId: ownerId,
    sessionId: uuidv7(),
    deviceId: null,
    role: Role.OWNER,
    branchIds,
    permissions: [...PERMISSION_KEYS],
  };
}

/** Adds photos to example products that still have none. */
async function photosOnly(dir: string) {
  const prisma = new PrismaClient();
  const app = await NestFactory.createApplicationContext(AppModule, {
    logger: ['error', 'warn'],
  });
  try {
    const owner = await prisma.staff.findFirst({
      where: { role: Role.OWNER, isActive: true },
    });
    if (!owner) throw new Error('No owner yet.');
    const user = ownerUserFor(owner.id, []);
    const photos = app.get(PhotosService);
    let added = 0;
    for (const p of PRODUCTS) {
      const product = await prisma.product.findFirst({
        where: { name: p.name, photoId: null },
      });
      if (!product) continue;
      const photoId = await uploadPhoto(photos, user, dir, p.photo);
      if (!photoId) continue;
      await prisma.product.update({
        where: { id: product.id },
        data: { photoId },
      });
      added++;
    }
    // A flavor or filling with its own photo key and no photo yet.
    for (const p of PRODUCTS) {
      for (const v of p.variants) {
        if (!v.photo) continue;
        const variant = await prisma.productVariant.findFirst({
          where: { name: v.name, photoId: null, product: { name: p.name } },
        });
        if (!variant) continue;
        const photoId = await uploadPhoto(photos, user, dir, v.photo);
        if (!photoId) continue;
        await prisma.productVariant.update({
          where: { id: variant.id },
          data: { photoId },
        });
        added++;
      }
    }
    console.log(`Photos added: ${added}.`);
  } finally {
    await app.close();
    await prisma.$disconnect();
  }
}

async function main() {
  const only = arg('--photos-only');
  if (only) return photosOnly(only);
  if (process.argv.includes('--refresh-catalog')) {
    return refreshCatalog(arg('--photos'));
  }
  const topUp = process.argv.includes('--top-up');
  if (!topUp && !process.argv.includes('--confirm')) {
    console.error(
      'Adds example data to this server. Run again with --confirm.',
    );
    process.exit(2);
  }
  let days = Number(arg('--days') ?? 28);
  const photoDir = arg('--photos');

  const prisma = new PrismaClient();
  const sales = await prisma.sale.count();
  const products = await prisma.product.count({ where: { isActive: true } });
  if (topUp && sales === 0) {
    console.error('No example sales yet; load them with --confirm first.');
    process.exit(1);
  }
  if (!topUp && (sales > 0 || products > 0)) {
    console.error(
      `This server already has ${sales} sales and ${products} products; example data only goes into an empty one.`,
    );
    process.exit(1);
  }

  const app = await NestFactory.createApplicationContext(AppModule, {
    logger: ['error', 'warn'],
  });
  const sync = app.get(SyncPushService);
  const photos = app.get(PhotosService);
  const ordersService = app.get(OrdersService);
  const oven = app.get(OvenService);
  const now = new Date();

  try {
    const branches = await prisma.branch.findMany({
      where: { isActive: true },
      orderBy: { createdAt: 'asc' },
    });
    if (branches.length === 0) throw new Error('No branches yet.');
    const owner = await prisma.staff.findFirst({
      where: { role: Role.OWNER, isActive: true },
    });
    if (!owner) throw new Error('No owner yet.');
    const ownerUser = ownerUserFor(
      owner.id,
      branches.map((b) => b.id),
    );
    const inBranch = (branchId: string, role: Role) =>
      prisma.staff.findFirst({
        where: {
          role,
          isActive: true,
          staffBranches: { some: { branchId } },
        },
        orderBy: { createdAt: 'asc' },
      });

    const variants: Variant[] = [];
    const customers: { id: string; name: string }[] = [];
    let turkeyId = '';
    let legId = '';
    // --top-up: the days since the last example sale, today included,
    // with the catalog and customers already on the server.
    let firstDay = -days;
    if (topUp) {
      variants.push(...(await variantsNow(prisma)));
      customers.push(
        ...(await prisma.customer.findMany({
          orderBy: { createdAt: 'asc' },
          select: { id: true, name: true },
        })),
      );
      const last = await prisma.sale.aggregate({
        where: { device: { name: 'Caja de ejemplo' } },
        _max: { occurredAt: true },
      });
      const lastDay = last._max.occurredAt
        ? localDate(last._max.occurredAt, 0)
        : localDate(now, -1);
      let gap = 0;
      while (localDate(now, -gap) > lastDay) gap++;
      firstDay = -(gap - 1);
      days = gap - 1;
      if (gap === 0) {
        console.log('The example sales already reach today.');
        return;
      }
      console.log(
        `Adding ${gap} day(s) of sales, from ${localDate(now, firstDay)}.`,
      );
    } else {
      // ---------------- Catalog and photos
      const categoryIds = new Map<Kind, string>();
      for (const [i, c] of CATEGORIES.entries()) {
        const id = uuidv7();
        await prisma.category.create({
          data: { id, name: c.name, color: c.color, sortOrder: i },
        });
        categoryIds.set(c.kind, id);
      }
      let photoCount = 0;
      for (const [i, p] of PRODUCTS.entries()) {
        const photoId = photoDir
          ? await uploadPhoto(photos, ownerUser, photoDir, p.photo)
          : null;
        if (photoId) photoCount++;
        const ivaRateId = IVA0;
        const iepsRateId = p.kind === 'galleta' ? IEPS8 : null;
        const fresh = p.kind === 'dulce' || p.kind === 'salado';
        const productId = uuidv7();
        await prisma.product.create({
          data: {
            id: productId,
            categoryId: categoryIds.get(p.kind)!,
            name: p.name,
            description: p.description,
            unit: 'PIECE',
            photoId,
            ivaRateId,
            iepsRateId,
            sortOrder: i,
            optionKind: p.optionKind ?? null,
            productionUnits: unitsFor(p),
            // Bread is sold at 30% off the day after, thrown out after two.
            dayOldDiscountAfterDays: fresh ? 1 : null,
            dayOldDiscountBp: fresh ? 3000 : null,
            dayOldWasteAfterDays: fresh ? 2 : null,
          },
        });
        for (const [j, v] of p.variants.entries()) {
          const id = uuidv7();
          const variantPhoto =
            photoDir && v.photo && v.photo !== p.photo
              ? await uploadPhoto(photos, ownerUser, photoDir, v.photo)
              : null;
          await prisma.productVariant.create({
            data: {
              id,
              productId,
              name: v.name,
              photoId: variantPhoto,
              sku: skuFor(p, j),
              priceCents: v.price,
              costCents: v.cost,
              unitsPerTray: v.tray ?? null,
              sortOrder: j,
            },
          });
          variants.push({
            id,
            productName: p.name,
            name: v.name,
            price: v.price,
            ivaBp: 0,
            ivaRateId,
            iepsBp: iepsRateId ? 800 : 0,
            iepsRateId,
            kind: p.kind,
            daily: v.daily,
            qty: v.qty,
          });
        }
      }
      console.log(
        `Catalog: ${PRODUCTS.length} products, ${variants.length} variants, ${photoCount} photos.`,
      );

      // ---------------- Oven service (Centro only)
      const main = branches[0];
      await oven.setBranch(ownerUser, main.id, true);
      const turkey = await oven.createRule(ownerUser, {
        name: 'Pavo',
        baseCents: 18000,
        perKgCents: 3000,
        ivaRateId: IVA16,
        sortOrder: 0,
      });
      turkeyId = turkey.id;
      const leg = await oven.createRule(ownerUser, {
        name: 'Pierna de cerdo',
        baseCents: 15000,
        perKgCents: 2500,
        ivaRateId: IVA16,
        sortOrder: 1,
      });
      legId = leg.id;

      // ---------------- Customers and orders (Centro)
      for (const [name, phone, notes] of [
        ['Cafetería La Esquina', '5551230001', 'Paga cada viernes.'],
        [
          'Hotel Plaza Real',
          '5551230002',
          'Entrega por la puerta de servicio.',
        ],
        ['Restaurante El Fogón', '5551230003', null],
        [
          'María Fernanda López',
          '5551230004',
          'Le gusta la concha recién salida.',
        ],
        ['Jorge Ramírez', '5551230005', null],
        ['Oficinas Grupo Norte', '5551230006', 'Factura a fin de mes.'],
        ['Lucía Hernández', '5551230007', null],
        ['Escuela Montessori Sol', '5551230008', 'Pedido de fin de curso.'],
      ] as const) {
        const c = await ordersService.createCustomer(ownerUser, {
          name,
          phone,
          rfc: null,
          notes,
        });
        customers.push({ id: c.id, name });
      }
      const v = (product: string, variant?: string) => {
        const found = variants.find(
          (x) => x.productName === product && (!variant || x.name === variant),
        );
        if (!found) throw new Error(`No ${product} ${variant ?? ''}`);
        return found.id;
      };
      const MON_SAT = 1 + 2 + 4 + 8 + 16 + 32;
      const today = localDate(now, 0);
      const orderSpecs = [
        {
          c: 0,
          kind: 'STANDING',
          weekdays: MON_SAT,
          start: localDate(now, -days),
          time: '07:00',
          lines: [
            [v('Bolillo'), 40],
            [v('Telera'), 20],
            [v('Cuernito'), 12],
          ],
          note: null,
        },
        {
          c: 1,
          kind: 'STANDING',
          weekdays: 127,
          start: localDate(now, -days),
          time: '06:30',
          lines: [
            [v('Concha', 'Vainilla'), 24],
            [v('Concha', 'Chocolate'), 24],
            [v('Cuernito'), 30],
          ],
          note: 'Desayuno buffet.',
        },
        {
          c: 2,
          kind: 'STANDING',
          weekdays: 16 + 32 + 64,
          start: localDate(now, -14),
          time: '11:00',
          lines: [
            [v('Baguette'), 8],
            [v('Chapata'), 10],
          ],
          note: null,
        },
        {
          c: 5,
          kind: 'STANDING',
          weekdays: 1 + 4 + 16,
          start: localDate(now, -7),
          time: '09:00',
          lines: [
            [v('Galleta con chispas'), 10],
            [v('Dona glaseada'), 10],
          ],
          note: 'Juntas de lunes, miércoles y viernes.',
        },
        {
          c: 3,
          kind: 'ONE_OFF',
          weekdays: 0,
          start: localDate(now, 2),
          time: '17:00',
          lines: [[v('Pastel tres leches', 'Entero (12 porciones)'), 1]],
          note: 'Escribir: Feliz cumpleaños, Ana.',
        },
        {
          c: 4,
          kind: 'ONE_OFF',
          weekdays: 0,
          start: `${today.slice(0, 4)}-12-24`,
          time: '12:00',
          lines: [
            [v('Panettone'), 2],
            [v('Buñuelos'), 3],
          ],
          note: null,
        },
        {
          c: 6,
          kind: 'ONE_OFF',
          weekdays: 0,
          start: `${Number(today.slice(0, 4)) + 1}-01-06`,
          time: '10:00',
          lines: [
            [v('Rosca de Reyes', 'Grande (20 a 25)'), 1],
            [v('Buñuelos'), 4],
          ],
          note: 'Rosca con 6 muñecos.',
        },
        {
          c: 7,
          kind: 'ONE_OFF',
          weekdays: 0,
          start: localDate(now, 5),
          time: '13:00',
          lines: [
            [v('Galleta con chispas'), 60],
            [v('Churro relleno', 'Cajeta'), 30],
          ],
          note: 'Festival de invierno.',
        },
      ] as const;
      for (const o of orderSpecs) {
        await ordersService.createOrder(ownerUser, {
          customerId: customers[o.c].id,
          branchId: main.id,
          kind: o.kind,
          weekdays: o.weekdays,
          startDate: o.start,
          endDate: null,
          pickupTime: o.time,
          missedRule: 'CHARGE',
          note: o.note,
          lines: o.lines.map(([variantId, quantity]) => ({
            variantId,
            quantity,
          })),
        });
      }
      console.log(
        `Customers: ${customers.length}, orders: ${orderSpecs.length}.`,
      );
    }

    // ---------------- Days of trade, through a demo till per branch
    let saleTotal = 0;
    let shiftTotal = 0;
    for (const [bi, branch] of branches.entries()) {
      const manager = await inBranch(branch.id, Role.BRANCH_MANAGER);
      const cashier = (await inBranch(branch.id, Role.CASHIER)) ?? manager;
      const baker = (await inBranch(branch.id, Role.BAKER)) ?? manager;
      if (!manager || !cashier || !baker) {
        console.log(`Skipping ${branch.name}: it needs a branch manager.`);
        continue;
      }
      const busy = bi === 0 ? 1 : 0.6;
      const lastTill = await prisma.device.aggregate({
        where: { branchId: branch.id },
        _max: { tillNumber: true },
      });
      const tillNumber = (lastTill._max.tillNumber ?? 0) + 1;
      const device: Device = await prisma.device.create({
        data: {
          id: uuidv7(),
          branchId: branch.id,
          name: 'Caja de ejemplo',
          type: 'TILL',
          status: 'ACTIVE',
          createdBy: owner.id,
          tillNumber,
          folioPrefix: folioPrefixFor(branch.code, tillNumber),
        },
      });
      let folio = 1;
      let z = 1;
      const push = async (
        type: string,
        occurredAt: Date,
        payload: Record<string, unknown>,
        id = uuidv7(),
      ) => {
        const [r] = (
          await sync.push(device, [
            { id, type, occurredAt: occurredAt.toISOString(), payload },
          ])
        ).results;
        if (r.status !== 'APPLIED') {
          throw new Error(
            `${type} at ${occurredAt.toISOString()}: ${r.message}`,
          );
        }
        return id;
      };

      for (let d = firstDay; d <= 0; d++) {
        const date = localDate(now, d);
        const nowMinute = Math.floor(
          (now.getTime() - at(date, 0).getTime()) / 60_000,
        );
        const closeAt = d === 0 ? Math.min(nowMinute - 5, 21 * 60) : 21 * 60;
        if (closeAt < 8 * 60) continue; // too early today: nothing yet
        const weekend = [0, 6].includes(weekday(date));
        const dayFactor = busy * (weekend ? 1.3 : 1) * (0.85 + rand() * 0.3);

        // What sells today, as baskets at times through the day.
        const baskets: {
          minute: number;
          lines: { v: Variant; quantity: number }[];
        }[] = [];
        const count = Math.round(70 * dayFactor);
        const weights = variants.map((x) => x.daily);
        const sum = weights.reduce((a, b) => a + b, 0);
        const pick = () => {
          let r = rand() * sum;
          for (const [i, w] of weights.entries()) {
            r -= w;
            if (r <= 0) return variants[i];
          }
          return variants[variants.length - 1];
        };
        for (let s = 0; s < count; s++) {
          const minute = saleMinute();
          if (minute >= closeAt - 2) continue;
          const lines: { v: Variant; quantity: number }[] = [];
          const size = chance(0.5) ? 1 : chance(0.6) ? 2 : 3;
          for (let k = 0; k < size; k++) {
            const x = pick();
            if (lines.some((l) => l.v.id === x.id)) continue;
            lines.push({ v: x, quantity: between(x.qty[0], x.qty[1]) });
          }
          baskets.push({ minute, lines });
        }
        baskets.sort((a, b) => a.minute - b.minute);

        // Morning production: what will sell plus a little extra.
        const need = new Map<string, number>();
        for (const b of baskets) {
          for (const l of b.lines)
            need.set(l.v.id, (need.get(l.v.id) ?? 0) + l.quantity);
        }
        const produced = new Map<string, number>();
        for (const x of variants) {
          const q =
            Math.ceil((need.get(x.id) ?? 0) * (1.08 + rand() * 0.12)) +
            between(0, 3);
          if (q <= 0) continue;
          produced.set(x.id, q);
          await push('stock.produced', at(date, 5 * 60 + 30), {
            variantId: x.id,
            quantity: q,
            producedOn: date,
            staffId: baker.id,
          });
        }

        // Open the till.
        const shiftId = uuidv7();
        const floatCents = 100000;
        await push(
          'shift.opened',
          at(date, 6 * 60 + 45),
          { staffId: cashier.id, floatCents, count: countFor(floatCents) },
          shiftId,
        );
        shiftTotal++;

        const sold: {
          id: string;
          minute: number;
          lines: {
            v: Variant;
            quantity: number;
            total: number;
            lineNo: number;
          }[];
        }[] = [];
        for (const b of baskets) {
          const lines = b.lines.map((x, i) => ({
            lineNo: i + 1,
            unitPriceCents: x.v.price,
            quantity: x.quantity,
            ivaBp: x.v.ivaBp,
            iepsBp: x.v.iepsBp,
          }));
          const totals = computeSaleTotals(lines);
          const given = tendered(totals.totalCents);
          const by = chance(0.85) ? cashier : manager;
          const saleId = await push('sale.completed', at(date, b.minute), {
            folio: folioFor(device.folioPrefix!, folio),
            folioNumber: folio,
            cashierStaffId: by.id,
            shiftId,
            lines: b.lines.map((x, i) => ({
              ...lines[i],
              ...totals.lines[i],
              dayOld: false,
              fullPriceCents: x.v.price,
              variantId: x.v.id,
              productName: x.v.productName,
              variantName: x.v.name,
              ivaRateId: x.v.ivaRateId,
              iepsRateId: x.v.iepsRateId,
              discount: null,
            })),
            orderDiscount: null,
            voidedLines: [],
            grossCents: totals.grossCents,
            discountCents: totals.discountCents,
            totalCents: totals.totalCents,
            payments: [
              {
                method: 'CASH',
                amountCents: totals.totalCents,
                tenderedCents: given,
                changeCents: given - totals.totalCents,
              },
            ],
          });
          folio++;
          saleTotal++;
          sold.push({
            id: saleId,
            minute: b.minute,
            lines: b.lines.map((x, i) => ({
              ...x,
              lineNo: i + 1,
              total: totals.lines[i].netCents,
            })),
          });
        }

        // Now and then a customer brings something back.
        if (sold.length > 5 && chance(0.3)) {
          const s = sold[between(0, sold.length - 1)];
          const l = s.lines[0];
          const t = splitTax(l.total, l.v.ivaBp, l.v.iepsBp);
          await push(
            'sale.refunded',
            at(date, Math.min(s.minute + between(10, 90), closeAt - 1)),
            {
              saleId: s.id,
              shiftId,
              kind: 'REFUND',
              reason: 'QUALITY',
              note: 'El cliente lo regresó en buen estado.',
              staffId: cashier.id,
              approverStaffId:
                cashier.id === manager.id ? owner.id : manager.id,
              lines: [
                {
                  lineNo: l.lineNo,
                  quantity: l.quantity,
                  amountCents: l.total,
                  ...t,
                  restock: false,
                },
              ],
              totalCents: l.total,
            },
          );
        }

        // Cash out for a supplier, and a bank drop most evenings.
        if (chance(0.35)) {
          await push('cash.movement', at(date, 11 * 60 + between(0, 50)), {
            shiftId,
            kind: 'OUT',
            amountCents: between(8, 30) * 1000,
            reason: 'SUPPLIER_PAYMENT',
            note: chance(0.5) ? 'Leche y crema' : 'Fruta para pasteles',
            staffId: manager.id,
            approverStaffId: null,
          });
        }
        if (sold.length > 30) {
          await push(
            'cash.movement',
            at(date, Math.min(19 * 60, closeAt - 3)),
            {
              shiftId,
              kind: 'OUT',
              amountCents: 200000,
              reason: 'BANK_DROP',
              note: null,
              staffId: manager.id,
              approverStaffId: null,
            },
          );
        }
        // An order paid in advance at the counter.
        if (bi === 0 && d > -10 && chance(0.25)) {
          await push('order.prepaid', at(date, between(9 * 60, 12 * 60)), {
            customerId: customers[between(0, 2)].id,
            shiftId,
            amountCents: between(5, 20) * 5000,
            staffId: cashier.id,
          });
        }

        // Unsold bread goes in the waste log at night.
        for (const x of variants) {
          if (x.kind !== 'dulce' && x.kind !== 'salado') continue;
          const left = (produced.get(x.id) ?? 0) - (need.get(x.id) ?? 0);
          if (left <= 1 || !chance(0.5)) continue;
          await push('stock.wasted', at(date, closeAt - 1), {
            variantId: x.id,
            quantity: Math.max(1, Math.floor(left / 2)),
            reason: chance(0.85) ? 'UNSOLD' : 'BURNT',
            lotId: null,
            staffId: baker.id,
          });
        }

        // Close with a count; mostly exact, sometimes off by a little.
        const expected = await expectedCash(prisma, shiftId, floatCents);
        // One evening four days ago comes up $85 short, so the Z report and
        // the flagged-shift list have something to show.
        const off =
          bi === 0 && d === -4
            ? -8500
            : chance(0.7)
              ? 0
              : between(-20, 20) * 100;
        const counted = Math.max(0, expected + off);
        const result = closeResult(
          {
            floatCents: 0,
            saleAmountsCents: [expected],
            cashInCents: [],
            cashOutCents: [],
            refundsCents: [],
          },
          counted,
          SALE_SETTINGS.cashVarianceFlagCents,
        );
        await push('shift.closed', at(date, closeAt), {
          shiftId,
          zNumber: z++,
          staffId: cashier.id,
          count: countFor(counted),
          countedCents: counted,
          expectedCents: expected,
          varianceCents: result.varianceCents,
          flagged: result.flagged,
          note: result.flagged ? 'Faltante revisado con la cajera.' : null,
        });
      }

      // A stock count three days ago, and Christmas oven tickets.
      if (!topUp)
        await push('stock.counted', at(localDate(now, -3), 21 * 60 + 10), {
          staffId: manager.id,
          lines: variants
            .filter((x) => x.kind === 'salado')
            .map((x) => ({ variantId: x.id, counted: between(0, 6) })),
        });
      if (bi === 0 && !topUp) {
        const rules = [
          { id: turkeyId, base: 18000, kg: 3000, what: 'Pavo relleno' },
          { id: legId, base: 15000, kg: 2500, what: 'Pierna adobada' },
        ];
        const names = [
          'Familia Torres',
          'Ana Gutiérrez',
          'Pedro Sánchez',
          'Rosa Medina',
          'Luis Ortega',
          'Carmen Díaz',
        ];
        for (const [i, name] of names.entries()) {
          const r = rules[i % 2];
          const grams = between(45, 95) * 100;
          const ticketId = await push(
            'oven.received',
            at(localDate(now, i < 3 ? -1 : 0), 9 * 60 + i * 20),
            {
              tag: `H-${String(i + 1).padStart(3, '0')}`,
              customerName: name,
              phone: `55512340${String(i + 10)}`,
              description: `${r.what}, charola de aluminio`,
              ruleId: r.id,
              weightGrams: grams,
              feeCents: ovenFee(r.base, r.kg, grams),
              requestedAt: at(
                localDate(now, 1),
                13 * 60 + i * 30,
              ).toISOString(),
              staffId: cashier.id,
              feeSaleId: null,
            },
          );
          if (i < 4) {
            await push('oven.status', at(localDate(now, 0), 7 * 60 + i * 10), {
              ticketId,
              status: i < 2 ? 'READY' : 'IN_OVEN',
              staffId: baker.id,
            });
          }
        }
      }

      // The demo till's work is done; it can never sync again.
      await prisma.device.update({
        where: { id: device.id },
        data: { status: 'REVOKED', revokedAt: new Date() },
      });
    }
    console.log(
      `Trade: ${saleTotal} sales in ${shiftTotal} shifts over ${days + 1} days.`,
    );
    console.log('Done.');
  } finally {
    await app.close();
    await prisma.$disconnect();
  }
}

/** The active catalog as sale lines need it, for --top-up. */
async function variantsNow(prisma: PrismaClient): Promise<Variant[]> {
  const rates = new Map(
    (await prisma.taxRate.findMany()).map((r) => [r.id, r.rateBp]),
  );
  const rows = await prisma.productVariant.findMany({
    where: {
      isActive: true,
      product: { isActive: true, category: { isActive: true } },
    },
    include: { product: { include: { category: true } } },
  });
  const known = [...PRODUCTS, ...EXTRA_PRODUCTS];
  return rows.map((r) => {
    const p = known.find((x) => x.name === r.product.name);
    const v = p?.variants.find((x) => x.name === r.name) ?? p?.variants[0];
    const kind =
      CATEGORIES.find((c) => c.name === r.product.category.name)?.kind ??
      'dulce';
    return {
      id: r.id,
      productName: r.product.name,
      name: r.name,
      price: r.priceCents,
      ivaBp: rates.get(r.product.ivaRateId) ?? 0,
      ivaRateId: r.product.ivaRateId,
      iepsBp: r.product.iepsRateId ? (rates.get(r.product.iepsRateId) ?? 0) : 0,
      iepsRateId: r.product.iepsRateId,
      kind,
      daily: v?.daily ?? 4,
      qty: v?.qty ?? [1, 2],
    };
  });
}

/** The drawer total the server expects, computed as it does at close. */
async function expectedCash(
  prisma: PrismaClient,
  shiftId: string,
  floatCents: number,
) {
  const [payments, refunds, movements, prepaid] = await Promise.all([
    prisma.payment.findMany({
      where: { sale: { shiftId }, method: PaymentMethod.CASH },
      select: { amountCents: true },
    }),
    prisma.refund.findMany({
      where: {
        shiftId,
        sale: { payments: { some: { method: PaymentMethod.CASH } } },
      },
      select: { totalCents: true },
    }),
    prisma.cashMovement.findMany({
      where: { shiftId },
      select: { kind: true, amountCents: true },
    }),
    prisma.prepaidEntry.findMany({
      where: { shiftId, kind: 'PAYMENT' },
      select: { amountCents: true },
    }),
  ]);
  const of = (k: CashMovementKind) =>
    movements.filter((m) => m.kind === k).map((m) => m.amountCents);
  return closeResult(
    {
      floatCents,
      saleAmountsCents: payments.map((p) => p.amountCents),
      cashInCents: of(CashMovementKind.IN),
      cashOutCents: of(CashMovementKind.OUT),
      refundsCents: refunds.map((r) => r.totalCents),
      prepaymentsCents: prepaid.map((p) => p.amountCents),
    },
    0,
    SALE_SETTINGS.cashVarianceFlagCents,
  ).expectedCents;
}

main().catch((err: unknown) => {
  const message = err instanceof Error ? err.message : String(err);
  console.error(`\nExample data stopped: ${message}`);
  process.exit(1);
});
