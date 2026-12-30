import { cellText, fit, layout, pdf, textWidth, wrap } from './pdf';

const head = {
  tradeName: 'Panadería La Espiga',
  legalName: 'La Espiga SA de CV',
  rfc: 'ESP010101AB1',
  address: 'Av. Juárez 12, Centro',
  phone: '55 1234 5678',
  logo: {
    width: 16,
    height: 2,
    data: Buffer.from([255, 0, 0, 255]).toString('base64'),
  },
};

describe('pdf', () => {
  it('measures and cuts text with the Helvetica widths', () => {
    expect(textWidth('0', 10)).toBeCloseTo(5.56);
    expect(textWidth('á', 10)).toBeCloseTo(textWidth('a', 10));
    const cut = fit('Pastel de tres leches grande', 40, 9);
    expect(cut.endsWith('…')).toBe(true);
    expect(textWidth(cut, 9)).toBeLessThanOrEqual(40);
    expect(wrap('Existencia al cierre', 50, 9, true).length).toBeGreaterThan(1);
  });

  it('prints pesos and plain numbers the Mexican way', () => {
    expect(cellText(1234.5, true)).toEqual(['$1,234.50', true]);
    expect(cellText(-3, false)).toEqual(['-3', true]);
    expect(cellText(null, false)).toEqual(['—', false]);
    expect(cellText('Concha', false)).toEqual(['Concha', false]);
  });

  it('turns the page sideways only when the table needs it', () => {
    const narrow = layout({
      header: ['Cliente', 'Saldo'],
      rows: [['Ana', 10]],
    });
    expect(narrow.pageW).toBeLessThan(narrow.pageH);
    const wide = layout({
      header: Array.from({ length: 13 }, (_, i) => `Columna número ${i}`),
      rows: [Array.from({ length: 13 }, () => 'Un texto bastante largo')],
    });
    expect(wide.pageW).toBeGreaterThan(wide.pageH);
    expect(wide.widths.reduce((a, b) => a + b, 0)).toBeLessThanOrEqual(
      wide.pageW - 72 + 0.01,
    );
  });

  it('writes a valid file with the letterhead, every page and its count', () => {
    const rows = Array.from({ length: 120 }, (_, i) => [
      `Producto ${i} (ñ)`,
      i,
      i * 1.5,
    ]);
    const file = pdf({
      title: 'Reporte de inventario',
      details: ['Periodo: 14/12/2026 – 20/12/2026'],
      footer: 'Generado el 20/12/2026 19:45 por Fernando · Cowbread POS',
      letterhead: head,
      table: { header: ['Producto', 'Piezas', 'Costo'], rows, money: [2] },
    });
    const text = file.toString('latin1');
    expect(text.startsWith('%PDF-1.4')).toBe(true);
    expect(text.trimEnd().endsWith('%%EOF')).toBe(true);
    const pages = Number(/\/Count (\d+)/.exec(text)![1]);
    expect(pages).toBeGreaterThan(1);
    expect(text).toContain(`(P\\341gina ${pages} de ${pages})`);
    expect(text).toContain('/ImageMask true');
    expect(text).toContain('(Panader\\355a La Espiga)');
    expect(text).toContain('(Producto 7 \\(\\361\\)) Tj');
    expect(text).toContain('($10.50) Tj');

    // Every cross-reference offset points at its object.
    const start = Number(/startxref\n(\d+)/.exec(text)![1]);
    const xref = text.slice(start).split('\n');
    const count = Number(xref[1].split(' ')[1]);
    for (let i = 1; i < count; i++) {
      const at = Number(xref[2 + i].slice(0, 10));
      expect(text.slice(at, at + `${i} 0 obj`.length)).toBe(`${i} 0 obj`);
    }
  });

  it('says so when there is nothing to print, and works without a logo', () => {
    const text = pdf({
      title: 'Saldos de clientes',
      details: [],
      footer: '',
      letterhead: { ...head, logo: null },
      table: { header: ['Cliente', 'Saldo'], rows: [] },
    }).toString('latin1');
    expect(text).toContain('(Sin datos en este periodo.)');
    expect(text).not.toContain('/XObject');
  });
});
