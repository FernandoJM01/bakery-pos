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

  it('checks flavors', () => {
    const list: CatalogList = {
      categories: [
        {
          name: 'Pan dulce',
          products: [
            {
              name: 'Concha',
              optionKind: 'FLAVOR',
              variants: [
                { name: 'Vainilla', price: '9.50', was: 'Concha vainilla' },
                { name: 'Chocolate', price: '9.50' },
              ],
            },
            { name: 'Concha vainilla', price: '9.50' },
            { name: 'Mordida', variants: [{ name: 'Vainilla', price: '10' }] },
            {
              name: 'Muffin',
              variants: [
                { name: 'Vainilla', price: '12' },
                { name: 'vainilla', price: 'x' },
              ],
            },
          ],
        },
      ],
    };
    expect(listProblems(list)).toEqual([
      '"Concha vainilla" is on the list twice.',
      '"Mordida" needs at least two variants.',
      '"Muffin vainilla" has a bad price "x".',
      '"Muffin vainilla" is twice.',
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
    expect(count).toBe(59);
    const concha = list.categories[0].products[0];
    expect(concha.name).toBe('Concha');
    expect(concha.variants?.map((v) => v.name)).toEqual([
      'Vainilla',
      'Chocolate',
    ]);
  });
});
