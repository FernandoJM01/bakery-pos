/**
 * A bakery's price list as a file (catalog/precios-cliente.json): categories,
 * each with products sold by the piece at one price. Pure checks, so the
 * loader can say what is wrong with a list before it touches the database.
 */
export interface ListProduct {
  name: string;
  /** Pesos, as written on the list: "9.50". */
  price: string;
}
export interface ListCategory {
  name: string;
  color?: string;
  products: ListProduct[];
}
export interface CatalogList {
  categories: ListCategory[];
}

/** "Pingüino" and "pinguino " are the same product. */
export function sameName(name: string): string {
  return name
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/\s+/g, ' ')
    .trim()
    .toLowerCase();
}

/** A product's photo file name: "Cuerno ajonjolí" → `cuerno-ajonjoli`. */
export function photoKey(name: string): string {
  return sameName(name)
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');
}

/** "9.50" → 950; anything that is not pesos with at most two decimals → null. */
export function priceCents(price: string): number | null {
  const m = /^(\d{1,6})(?:\.(\d{1,2}))?$/.exec(price.trim());
  if (!m) return null;
  return Number(m[1]) * 100 + Number((m[2] ?? '0').padEnd(2, '0'));
}

/** Everything wrong with a list, in words; empty when it can be loaded. */
export function listProblems(list: CatalogList): string[] {
  const problems: string[] = [];
  const seen = new Set<string>();
  if (!Array.isArray(list?.categories) || list.categories.length === 0) {
    return ['The list has no categories.'];
  }
  for (const c of list.categories) {
    if (!c.name?.trim() || c.name.length > 60) {
      problems.push(`Category name "${c.name}" is empty or too long.`);
    }
    if (c.color && !/^#[0-9A-Fa-f]{6}$/.test(c.color)) {
      problems.push(`Category "${c.name}" has a bad color ${c.color}.`);
    }
    for (const p of c.products ?? []) {
      if (!p.name?.trim() || p.name.length > 80) {
        problems.push(`Product name "${p.name}" is empty or too long.`);
      }
      const cents = priceCents(String(p.price ?? ''));
      if (cents === null || cents <= 0) {
        problems.push(`"${p.name}" has a bad price "${p.price}".`);
      }
      const key = sameName(p.name ?? '');
      if (seen.has(key)) problems.push(`"${p.name}" is on the list twice.`);
      seen.add(key);
    }
  }
  return problems;
}
