import { deflateRawSync } from 'node:zlib';
import { manifestInfo, zipEntry } from './apk';
import { versionCodeOf } from './app-releases.service';
import { versionHeader } from '../devices/guards/device.guard';

/** A one-file zip, the way an APK stores AndroidManifest.xml. */
function zip(name: string, data: Buffer): Buffer {
  const packed = deflateRawSync(data);
  const n = Buffer.from(name);
  const local = Buffer.alloc(30);
  local.writeUInt32LE(0x04034b50, 0);
  local.writeUInt16LE(8, 8);
  local.writeUInt32LE(packed.length, 18);
  local.writeUInt32LE(data.length, 22);
  local.writeUInt16LE(n.length, 26);
  const central = Buffer.alloc(46);
  central.writeUInt32LE(0x02014b50, 0);
  central.writeUInt16LE(8, 10);
  central.writeUInt32LE(packed.length, 20);
  central.writeUInt32LE(data.length, 24);
  central.writeUInt16LE(n.length, 28);
  central.writeUInt32LE(0, 42);
  const cdStart = local.length + n.length + packed.length;
  const end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0);
  end.writeUInt16LE(1, 8);
  end.writeUInt16LE(1, 10);
  end.writeUInt32LE(central.length + n.length, 12);
  end.writeUInt32LE(cdStart, 16);
  return Buffer.concat([local, n, packed, central, n, end]);
}

describe('app updates (M30)', () => {
  it('reads a file out of a zip', () => {
    const z = zip('AndroidManifest.xml', Buffer.from('hello'));
    expect(zipEntry(z, 'AndroidManifest.xml')?.toString()).toBe('hello');
    expect(zipEntry(z, 'other')).toBeNull();
  });

  it('refuses what is not a binary manifest', () => {
    expect(manifestInfo(Buffer.from('<manifest/>'))).toBeNull();
  });

  it('takes the versionCode from the till header', () => {
    expect(versionCodeOf('1.1.0+2')).toBe(2);
    expect(versionCodeOf('1.0.0')).toBeNull();
    expect(versionCodeOf(null)).toBeNull();
    expect(versionHeader('1.1.0+2')).toBe('1.1.0+2');
    expect(versionHeader('evil<script>')).toBeNull();
  });
});
