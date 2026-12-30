import type { Branch, BranchReceipt, ReceiptSettings } from '@prisma/client';
import { resolve } from './receipt.service';

const company: ReceiptSettings = {
  id: 'default',
  design: 'classic_saver',
  tradeName: 'Los Bisquets Emmanuel',
  legalName: 'Panificadora SA de CV',
  rfc: 'PAN010101AAA',
  address: 'Domicilio de la empresa',
  phone: '442 000 0000',
  footer: 'Gracias',
  qrUrl: 'https://empresa.mx',
  logo: { width: 8, height: 1, data: 'AA==' },
  updatedAt: new Date('2026-12-19T10:00:00Z'),
  updatedById: null,
};

const branch: Branch = {
  id: '0192e2b0-0000-7000-8000-000000000001',
  code: 'NORTE',
  name: 'Sucursal Norte',
  address: 'Av. Hidalgo 210',
  phone: '442 123 4567',
  timezone: 'America/Mexico_City',
  isActive: true,
  ovenEnabled: false,
  createdAt: new Date('2026-12-01T00:00:00Z'),
  updatedAt: new Date('2026-12-18T10:00:00Z'),
};

const own = (o: Partial<BranchReceipt>): BranchReceipt => ({
  branchId: branch.id,
  tradeName: null,
  footer: null,
  ownStyle: false,
  design: null,
  qrUrl: null,
  logo: null,
  updatedAt: new Date('2026-12-20T09:00:00Z'),
  updatedById: null,
  ...o,
});

describe('a branch ticket (M28)', () => {
  it('prints its own address and phone, the rest from the company', () => {
    const r = resolve(company, branch, null);
    expect(r.address).toBe('Av. Hidalgo 210');
    expect(r.phone).toBe('442 123 4567');
    expect(r.tradeName).toBe('Los Bisquets Emmanuel');
    expect(r.design).toBe('classic_saver');
    expect(r.logo).toEqual(company.logo);
    expect(r.updatedAt).toBe('2026-12-19T10:00:00.000Z');
  });

  it("never prints another branch's address: none until it has one", () => {
    const r = resolve(company, { ...branch, address: null, phone: null }, null);
    expect(r.address).toBe('');
    expect(r.phone).toBe('');
  });

  it("its own name and footer win; the style stays the company's", () => {
    const r = resolve(
      company,
      branch,
      own({
        tradeName: 'Bisquets Norte',
        footer: 'Pide tus roscas',
        design: 'modern',
      }),
    );
    expect(r.tradeName).toBe('Bisquets Norte');
    expect(r.footer).toBe('Pide tus roscas');
    expect(r.design).toBe('classic_saver');
    expect(r.updatedAt).toBe('2026-12-20T09:00:00.000Z');
  });

  it('with its own style, design, QR and logo are its own, even none', () => {
    const r = resolve(
      company,
      branch,
      own({ ownStyle: true, design: 'modern', qrUrl: '', logo: null }),
    );
    expect(r.design).toBe('modern');
    expect(r.qrUrl).toBe('');
    expect(r.logo).toBeNull();
  });

  it('nothing set anywhere: the till keeps what it has', () => {
    const r = resolve(null, { ...branch, address: null, phone: null }, null);
    expect(r.updatedAt).toBeNull();
  });
});
