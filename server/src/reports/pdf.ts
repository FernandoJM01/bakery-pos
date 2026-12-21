/**
 * A minimal PDF writer for the report exports (M29): a letterhead with the
 * business's logo and details, one table that runs over as many pages as it
 * needs with its header repeated, and a footer with the page count. Like
 * the XLSX writer it needs no dependency: the standard Helvetica fonts, the
 * ticket logo as a 1-bit image, and plain drawing.
 */
import { Cell } from './xlsx';

export interface PdfLogo {
  width: number;
  height: number;
  /** 1 bit per dot, 1 = black, rows padded to whole bytes, base64. */
  data: string;
}

export interface Letterhead {
  tradeName: string;
  legalName: string;
  rfc: string;
  address: string;
  phone: string;
  logo: PdfLogo | null;
}

export interface PdfTable {
  header: string[];
  rows: Cell[][];
  /** Columns that hold pesos: printed as $1,234.50. */
  money?: number[];
  /** The last row is the totals: printed in bold over a line. */
  totals?: boolean;
}

export interface PdfReport {
  title: string;
  /** Lines under the title on the right: period, branch, ... */
  details: string[];
  /** Left of the footer, e.g. who generated it and when. */
  footer: string;
  letterhead: Letterhead;
  table: PdfTable;
}

// Helvetica and Helvetica-Bold advance widths (1/1000 em) for ASCII 32-126.
const REGULAR = [
  278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278,
  278, 556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 278, 278, 584, 584,
  584, 556, 1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556,
  833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 278,
  278, 278, 469, 556, 333, 556, 556, 500, 556, 556, 278, 556, 556, 222, 222,
  500, 222, 833, 556, 556, 556, 556, 333, 500, 278, 556, 500, 722, 500, 500,
  500, 334, 260, 334, 584,
];
const BOLD = [
  278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278,
  278, 556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 333, 333, 584, 584,
  584, 611, 975, 722, 722, 722, 722, 667, 611, 778, 722, 278, 556, 722, 611,
  833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 333,
  278, 333, 584, 556, 333, 556, 611, 556, 611, 556, 333, 611, 611, 278, 278,
  556, 278, 889, 611, 611, 611, 611, 389, 556, 333, 611, 556, 778, 556, 556,
  500, 389, 280, 389, 584,
];

/** The Windows-1252 bytes the standard fonts use; others become '?'. */
const SPECIAL: Record<string, number> = {
  '€': 0x80,
  '‚': 0x82,
  '„': 0x84,
  '…': 0x85,
  '‘': 0x91,
  '’': 0x92,
  '“': 0x93,
  '”': 0x94,
  '•': 0x95,
  '–': 0x96,
  '—': 0x97,
};

function winAnsi(s: string): number[] {
  const out: number[] = [];
  for (const ch of s) {
    const c = ch.codePointAt(0)!;
    if (SPECIAL[ch] !== undefined) out.push(SPECIAL[ch]);
    else if ((c >= 32 && c < 127) || (c >= 0xa0 && c <= 0xff)) out.push(c);
    else if (c === 9 || c === 10 || c === 13) out.push(32);
    else out.push(63);
  }
  return out;
}

/** Width of [s] in points. Accented letters measure as their base letter. */
export function textWidth(s: string, size: number, bold = false): number {
  const table = bold ? BOLD : REGULAR;
  let w = 0;
  for (const ch of s) {
    let c = ch.codePointAt(0)!;
    if (c > 126) {
      const base = ch.normalize('NFD').codePointAt(0)!;
      c = base <= 126 ? base : 0;
    }
    w += c >= 32 && c <= 126 ? table[c - 32] : 556;
  }
  return (w * size) / 1000;
}

/** [s] cut with an ellipsis so it fits [max] points. */
export function fit(s: string, max: number, size: number, bold = false) {
  if (textWidth(s, size, bold) <= max) return s;
  const chars = [...s];
  while (chars.length && textWidth(chars.join('') + '…', size, bold) > max) {
    chars.pop();
  }
  return chars.join('') + '…';
}

/** [s] in lines of at most [max] points, words kept whole when they fit. */
export function wrap(s: string, max: number, size: number, bold = false) {
  const lines: string[] = [];
  let line = '';
  for (const word of s.split(/\s+/).filter(Boolean)) {
    const next = line ? `${line} ${word}` : word;
    if (!line || textWidth(next, size, bold) <= max) line = next;
    else {
      lines.push(line);
      line = word;
    }
  }
  if (line) lines.push(line);
  return lines.map((l) => fit(l, max, size, bold));
}

function money(n: number): string {
  const sign = n < 0 ? '-' : '';
  const [int, dec] = Math.abs(n).toFixed(2).split('.');
  return `${sign}$${int.replace(/\B(?=(\d{3})+(?!\d))/g, ',')}.${dec}`;
}

function number(n: number): string {
  const s = String(Number(Math.abs(n).toFixed(2)));
  const [int, dec] = s.split('.');
  const grouped = int.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return `${n < 0 ? '-' : ''}${grouped}${dec ? `.${dec}` : ''}`;
}

/** What a cell prints, and whether it lines up on the right. */
export function cellText(v: Cell, isMoney: boolean): [string, boolean] {
  if (v == null) return ['—', isMoney];
  if (typeof v === 'number') return [isMoney ? money(v) : number(v), true];
  return [v, false];
}

type Rgb = [number, number, number];
const INK: Rgb = [0.11, 0.098, 0.09]; // #1C1917
const MUTED: Rgb = [0.341, 0.325, 0.306]; // #57534E
const ACCENT: Rgb = [0.761, 0.255, 0.047]; // #C2410C terracotta
const LINE: Rgb = [0.906, 0.898, 0.894]; // #E7E5E4
const ZEBRA: Rgb = [0.98, 0.976, 0.969]; // #FAF9F7
const WHITE: Rgb = [1, 1, 1];

class Page {
  readonly ops: string[] = [];
  usesLogo = false;

  color(c: Rgb, stroke = false) {
    this.ops.push(
      `${c.map((x) => x.toFixed(3)).join(' ')} ${stroke ? 'RG' : 'rg'}`,
    );
  }

  rect(x: number, y: number, w: number, h: number, fill: Rgb) {
    this.color(fill);
    this.ops.push(
      `${x.toFixed(2)} ${y.toFixed(2)} ${w.toFixed(2)} ${h.toFixed(2)} re f`,
    );
  }

  line(x1: number, y1: number, x2: number, y2: number, c: Rgb, width = 0.5) {
    this.color(c, true);
    this.ops.push(
      `${width} w ${x1.toFixed(2)} ${y1.toFixed(2)} m ${x2.toFixed(2)} ${y2.toFixed(2)} l S`,
    );
  }

  text(
    s: string,
    x: number,
    y: number,
    size: number,
    opts: { bold?: boolean; color?: Rgb; align?: 'left' | 'right' } = {},
  ) {
    if (!s) return;
    const bold = opts.bold ?? false;
    const left = opts.align === 'right' ? x - textWidth(s, size, bold) : x;
    this.color(opts.color ?? INK);
    const bytes = winAnsi(s)
      .map((b) => {
        const ch = String.fromCharCode(b);
        if (ch === '(' || ch === ')' || ch === '\\') return `\\${ch}`;
        return b < 32 || b > 126 ? `\\${b.toString(8).padStart(3, '0')}` : ch;
      })
      .join('');
    this.ops.push(
      `BT /${bold ? 'F2' : 'F1'} ${size} Tf ${left.toFixed(2)} ${y.toFixed(2)} Td (${bytes}) Tj ET`,
    );
  }

  logo(x: number, y: number, w: number, h: number) {
    this.usesLogo = true;
    this.color(INK);
    this.ops.push(
      `q ${w.toFixed(2)} 0 0 ${h.toFixed(2)} ${x.toFixed(2)} ${y.toFixed(2)} cm /Im1 Do Q`,
    );
  }
}

const MARGIN = 36;
const PAD = 5;

interface Layout {
  pageW: number;
  pageH: number;
  size: number;
  widths: number[];
}

/** Portrait when the table fits, landscape when not, smaller type last. */
export function layout(t: PdfTable): Layout {
  const isMoney = (i: number) => t.money?.includes(i) ?? false;
  const natural = (size: number) =>
    t.header.map((h, i) => {
      const word = Math.max(
        ...h.split(/\s+/).map((w) => textWidth(w, size, true)),
      );
      let cells = 0;
      for (const r of t.rows) {
        const [s] = cellText(r[i] ?? null, isMoney(i));
        cells = Math.max(cells, textWidth(s, size, t.totals === true));
      }
      return Math.min(Math.max(word, cells), 230) + PAD * 2 + 1;
    });
  const sum = (xs: number[]) => xs.reduce((a, b) => a + b, 0);

  for (const [pageW, pageH, size] of [
    [595.28, 841.89, 9],
    [841.89, 595.28, 9],
    [841.89, 595.28, 7.5],
  ]) {
    const nat = natural(size);
    const avail = pageW - MARGIN * 2;
    if (sum(nat) <= avail || size === 7.5) {
      return { pageW, pageH, size, widths: spread(t, nat, avail) };
    }
  }
  throw new Error('unreachable');
}

/** Columns grown or squeezed to the page; numbers keep their width. */
function spread(t: PdfTable, nat: number[], avail: number): number[] {
  const numeric = nat.map((_, i) =>
    t.rows.every((r) => r[i] == null || typeof r[i] === 'number'),
  );
  const fixed = nat.reduce((a, w, i) => a + (numeric[i] ? w : 0), 0);
  const flex = nat.reduce((a, w, i) => a + (numeric[i] ? 0 : w), 0);
  if (flex === 0) {
    const k = avail / fixed;
    return nat.map((w) => w * k);
  }
  const k = Math.max(avail - fixed, 0) / flex;
  const out = nat.map((w, i) => (numeric[i] ? w : Math.max(w * k, 36)));
  const total = out.reduce((a, b) => a + b, 0);
  return total > avail ? out.map((w) => (w * avail) / total) : out;
}

function drawLetterhead(p: Page, r: PdfReport, l: Layout, logoAspect: number) {
  const top = l.pageH - MARGIN;
  const head = r.letterhead;
  let x = MARGIN;
  if (head.logo) {
    const h = 54;
    const w = Math.min(h * logoAspect, 140);
    p.logo(MARGIN, top - w / logoAspect, w, w / logoAspect);
    x += w + 12;
  }
  const right = l.pageW - MARGIN;
  const titleW = Math.max(
    textWidth(r.title, 14, true),
    ...r.details.map((d) => textWidth(d, 8.5)),
  );
  const nameMax = right - titleW - 24 - x;
  let y = top - 13;
  p.text(fit(head.tradeName || 'Mi negocio', nameMax, 15, true), x, y, 15, {
    bold: true,
  });
  y -= 14;
  const legal = [head.legalName, head.rfc && `RFC ${head.rfc}`]
    .filter(Boolean)
    .join(' · ');
  for (const s of [legal, head.address, head.phone && `Tel. ${head.phone}`]) {
    if (!s) continue;
    p.text(fit(s, nameMax, 8.5), x, y, 8.5, { color: MUTED });
    y -= 11;
  }

  let ry = top - 13;
  p.text(r.title, right, ry, 14, { bold: true, color: ACCENT, align: 'right' });
  ry -= 15;
  for (const d of r.details) {
    p.text(d, right, ry, 8.5, { color: MUTED, align: 'right' });
    ry -= 11;
  }
  const bottom = Math.min(y, ry, head.logo ? top - 54 : y) - 6;
  p.line(MARGIN, bottom, right, bottom, ACCENT, 1.5);
  return bottom - 14;
}

function drawFooter(p: Page, r: PdfReport, l: Layout, n: number, of: number) {
  const y = MARGIN - 8;
  p.line(MARGIN, y + 12, l.pageW - MARGIN, y + 12, LINE, 0.75);
  const pageText = `Página ${n} de ${of}`;
  p.text(
    fit(r.footer, l.pageW - MARGIN * 2 - textWidth(pageText, 8) - 20, 8),
    MARGIN,
    y,
    8,
    { color: MUTED },
  );
  p.text(pageText, l.pageW - MARGIN, y, 8, { color: MUTED, align: 'right' });
}

/** The report as a PDF file. */
export function pdf(r: PdfReport): Buffer {
  const t = r.table;
  const l = layout(t);
  const isMoney = (i: number) => t.money?.includes(i) ?? false;
  const logo = r.letterhead.logo;
  const aspect = logo && logo.height > 0 ? logo.width / logo.height : 1;

  const size = l.size;
  const rowH = size * 2;
  const headLines = t.header.map((h, i) =>
    wrap(h, l.widths[i] - PAD * 2, size, true),
  );
  const headH = Math.max(...headLines.map((x) => x.length)) * (size + 2) + 8;
  const floor = MARGIN + 22;

  const pages: Page[] = [];
  let page!: Page;
  let y = 0;
  const startPage = () => {
    page = new Page();
    pages.push(page);
    y = drawLetterhead(page, r, l, aspect);
    // The column titles, white on the accent colour.
    page.rect(MARGIN, y - headH, sum(l.widths), headH, ACCENT);
    let x = MARGIN;
    t.header.forEach((_, i) => {
      const right = t.rows.some((row) => typeof row[i] === 'number');
      headLines[i].forEach((s, k) => {
        page.text(
          s,
          right ? x + l.widths[i] - PAD : x + PAD,
          y - 4 - (k + 1) * (size + 2) + 2,
          size,
          { bold: true, color: WHITE, align: right ? 'right' : 'left' },
        );
      });
      x += l.widths[i];
    });
    y -= headH;
  };
  startPage();

  if (t.rows.length === 0) {
    page.text('Sin datos en este periodo.', MARGIN + PAD, y - rowH + 6, size, {
      color: MUTED,
    });
  }
  const numericColumn = t.header.map((_, i) =>
    t.rows.some((r) => typeof r[i] === 'number'),
  );
  t.rows.forEach((row, ri) => {
    if (y - rowH < floor) startPage();
    const isTotal = t.totals === true && ri === t.rows.length - 1;
    if (isTotal) {
      page.line(MARGIN, y, MARGIN + sum(l.widths), y, INK, 1);
    } else if (ri % 2 === 1) {
      page.rect(MARGIN, y - rowH, sum(l.widths), rowH, ZEBRA);
    }
    let x = MARGIN;
    row.forEach((v, i) => {
      const [s, numeric] = cellText(v, isMoney(i));
      const right = numeric || numericColumn[i];
      const shown = fit(s, l.widths[i] - PAD * 2, size, isTotal);
      page.text(
        shown,
        right ? x + l.widths[i] - PAD : x + PAD,
        y - rowH + (rowH - size) / 2 + 1.5,
        size,
        { bold: isTotal, align: right ? 'right' : 'left' },
      );
      x += l.widths[i];
    });
    y -= rowH;
    if (!isTotal) page.line(MARGIN, y, MARGIN + sum(l.widths), y, LINE, 0.4);
  });
  pages.forEach((p, i) => drawFooter(p, r, l, i + 1, pages.length));

  return assemble(pages, l, logo);
}

function sum(xs: number[]) {
  return xs.reduce((a, b) => a + b, 0);
}

/** The objects, the cross-reference table and the trailer. */
function assemble(pages: Page[], l: Layout, logo: PdfLogo | null): Buffer {
  const objects: Buffer[] = [];
  const add = (b: Buffer | string) => {
    objects.push(typeof b === 'string' ? Buffer.from(b, 'latin1') : b);
    return objects.length;
  };
  const catalog = add('');
  const pagesId = add('');
  const f1 = add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
  );
  const f2 = add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>',
  );
  let im = 0;
  if (logo) {
    const data = Buffer.from(logo.data, 'base64');
    im = add(
      Buffer.concat([
        Buffer.from(
          `<< /Type /XObject /Subtype /Image /Width ${logo.width} /Height ${logo.height} /ImageMask true /BitsPerComponent 1 /Decode [1 0] /Length ${data.length} >>\nstream\n`,
          'latin1',
        ),
        data,
        Buffer.from('\nendstream', 'latin1'),
      ]),
    );
  }
  const kids: number[] = [];
  for (const p of pages) {
    const content = Buffer.from(p.ops.join('\n'), 'latin1');
    const c = add(
      Buffer.concat([
        Buffer.from(`<< /Length ${content.length} >>\nstream\n`, 'latin1'),
        content,
        Buffer.from('\nendstream', 'latin1'),
      ]),
    );
    const xobj = p.usesLogo && im ? ` /XObject << /Im1 ${im} 0 R >>` : '';
    kids.push(
      add(
        `<< /Type /Page /Parent ${pagesId} 0 R /MediaBox [0 0 ${l.pageW} ${l.pageH}] /Resources << /Font << /F1 ${f1} 0 R /F2 ${f2} 0 R >>${xobj} >> /Contents ${c} 0 R >>`,
      ),
    );
  }
  objects[catalog - 1] = Buffer.from(
    `<< /Type /Catalog /Pages ${pagesId} 0 R >>`,
    'latin1',
  );
  objects[pagesId - 1] = Buffer.from(
    `<< /Type /Pages /Kids [${kids.map((k) => `${k} 0 R`).join(' ')}] /Count ${kids.length} >>`,
    'latin1',
  );

  const parts: Buffer[] = [
    Buffer.from('%PDF-1.4\n%\xe2\xe3\xcf\xd3\n', 'latin1'),
  ];
  const offsets: number[] = [];
  let length = parts[0].length;
  objects.forEach((o, i) => {
    offsets.push(length);
    const b = Buffer.concat([
      Buffer.from(`${i + 1} 0 obj\n`, 'latin1'),
      o,
      Buffer.from('\nendobj\n', 'latin1'),
    ]);
    parts.push(b);
    length += b.length;
  });
  const xref = [
    'xref',
    `0 ${objects.length + 1}`,
    '0000000000 65535 f ',
    ...offsets.map((o) => `${String(o).padStart(10, '0')} 00000 n `),
    'trailer',
    `<< /Size ${objects.length + 1} /Root ${catalog} 0 R >>`,
    'startxref',
    String(length),
    '%%EOF\n',
  ].join('\n');
  parts.push(Buffer.from(xref, 'latin1'));
  return Buffer.concat(parts);
}
