import { splitActions } from '../audit/audit.service';
import { pendingHeader } from '../devices/guards/device.guard';
import { tillHealth } from './sync-overview.service';

describe('M29 back office helpers', () => {
  const now = new Date('2026-12-21T18:00:00Z');
  const ago = (min: number) => new Date(now.getTime() - min * 60_000);

  it('a till is online, late or offline by when it last talked', () => {
    expect(tillHealth(null, now)).toBe('NEVER');
    expect(tillHealth(ago(2), now)).toBe('ONLINE');
    expect(tillHealth(ago(30), now)).toBe('LATE');
    expect(tillHealth(ago(180), now)).toBe('OFFLINE');
  });

  it('reads the pending count header only when it is a plain number', () => {
    expect(pendingHeader('14')).toBe(14);
    expect(pendingHeader(' 0 ')).toBe(0);
    expect(pendingHeader(['3'])).toBe(3);
    expect(pendingHeader(undefined)).toBeNull();
    expect(pendingHeader('-1')).toBeNull();
    expect(pendingHeader('abc')).toBeNull();
  });

  it('splits a comma separated list of actions', () => {
    expect(splitActions('sale.voided, cash.movement,,')).toEqual([
      'sale.voided',
      'cash.movement',
    ]);
    expect(splitActions(undefined)).toEqual([]);
  });
});
