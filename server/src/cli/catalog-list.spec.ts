import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import {
  CatalogList,
  listProblems,
  priceCents,
  photoKey,
  sameName,
} from './catalog-list';

describe('catalog list', () => {
  it('reads prices in pesos', () => {
    expect(priceCents('9.50')).toBe(950);
    expect(priceCents('9.5')).toBe(950);
    expect(priceCents('13')).toBe(1300);
    expect(priceCents('11.05')).toBe(1105);
    expect(priceCents('$9.50')).toBeNull();
    expect(priceCents('9,50')).toBeNull();
    expect(priceCents('9.505')).toBeNull();
  });

  it('treats accents, case and spaces as the same name', () => {
    expect(sameName(' Pingüino ')).toBe(sameName('pinguino'));
    expect(sameName('Cuerno  ajonjolí')).toBe('cuerno ajonjoli');
  });

  it('names photo files after the product', () => {
    expect(photoKey('Cuerno ajonjolí')).toBe('cuerno-ajonjoli');
    expect(photoKey(' Pingüino ')).toBe('pinguino');
    expect(photoKey('Rollito de jamón')).toBe('rollito-de-jamon');
  });

  it('finds repeated products and bad prices', () => {
    const list: CatalogList = {
      categories: [
        {
          name: 'Pan dulce',
          products: [
            { name: 'Cono hojaldre', price: '13.00' },
            { name: 'Cono Hojaldre', price: '13.00' },
            { name: 'Dona', price: 'trece' },
          ],
        },
      ],
    };
    expect(listProblems(list)).toEqual([
      '"Cono Hojaldre" is on the list twice.',
      '"Dona" has a bad price "trece".',
    ]);
  });

  it("the client's list loads as it is", () => {
    const list = JSON.parse(
      readFileSync(
        join(__dirname, '../../catalog/precios-cliente.json'),
        'utf8',
      ),
    ) as CatalogList;
    expect(listProblems(list)).toEqual([]);
    const count = list.categories.reduce((n, c) => n + c.products.length, 0);
    expect(count).toBe(61);
  });
});
