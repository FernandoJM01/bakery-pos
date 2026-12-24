import { inflateRawSync } from 'node:zlib';

/** What an APK says about itself in its AndroidManifest.xml. */
export interface ApkInfo {
  packageName: string;
  versionCode: number;
  versionName: string;
}

const VERSION_CODE = 0x0101021b;
const VERSION_NAME = 0x0101021c;

/** One file out of a zip (an APK is one), or null when it is not there. */
export function zipEntry(zip: Buffer, name: string): Buffer | null {
  // The end of central directory record sits in the last 64 KiB + 22 bytes.
  const from = Math.max(0, zip.length - 65_557);
  let eocd = -1;
  for (let i = zip.length - 22; i >= from; i--) {
    if (zip.readUInt32LE(i) === 0x06054b50) {
      eocd = i;
      break;
    }
  }
  if (eocd < 0) return null;
  const entries = zip.readUInt16LE(eocd + 10);
  let p = zip.readUInt32LE(eocd + 16);
  for (let n = 0; n < entries; n++) {
    if (p + 46 > zip.length || zip.readUInt32LE(p) !== 0x02014b50) return null;
    const method = zip.readUInt16LE(p + 10);
    const size = zip.readUInt32LE(p + 20);
    const nameLen = zip.readUInt16LE(p + 28);
    const extraLen = zip.readUInt16LE(p + 30);
    const commentLen = zip.readUInt16LE(p + 32);
    const local = zip.readUInt32LE(p + 42);
    const entryName = zip.toString('utf8', p + 46, p + 46 + nameLen);
    if (entryName === name) {
      if (zip.readUInt32LE(local) !== 0x04034b50) return null;
      const start =
        local +
        30 +
        zip.readUInt16LE(local + 26) +
        zip.readUInt16LE(local + 28);
      const data = zip.subarray(start, start + size);
      if (method === 0) return Buffer.from(data);
      if (method === 8) return inflateRawSync(data);
      return null;
    }
    p += 46 + nameLen + extraLen + commentLen;
  }
  return null;
}

function strings(xml: Buffer, at: number): string[] {
  const count = xml.readUInt32LE(at + 8);
  const utf8 = (xml.readUInt32LE(at + 16) & 0x100) !== 0;
  const stringsStart = at + xml.readUInt32LE(at + 20);
  const out: string[] = [];
  for (let i = 0; i < count; i++) {
    let p = stringsStart + xml.readUInt32LE(at + 28 + i * 4);
    if (utf8) {
      // UTF-16 length, then UTF-8 length, each 1 or 2 bytes.
      p += xml[p] & 0x80 ? 2 : 1;
      let len = xml[p];
      if (len & 0x80) {
        len = ((len & 0x7f) << 8) | xml[p + 1];
        p += 2;
      } else p += 1;
      out.push(xml.toString('utf8', p, p + len));
    } else {
      let len = xml.readUInt16LE(p);
      if (len & 0x8000) {
        len = ((len & 0x7fff) << 16) | xml.readUInt16LE(p + 2);
        p += 4;
      } else p += 2;
      out.push(xml.toString('utf16le', p, p + len * 2));
    }
  }
  return out;
}

/** Reads package, versionCode and versionName from the binary manifest. */
export function manifestInfo(xml: Buffer): ApkInfo | null {
  if (xml.length < 8 || xml.readUInt16LE(0) !== 0x0003) return null;
  let pool: string[] = [];
  let resIds: number[] = [];
  let p = xml.readUInt16LE(2);
  while (p + 8 <= xml.length) {
    const type = xml.readUInt16LE(p);
    const size = xml.readUInt32LE(p + 4);
    if (size < 8) return null;
    if (type === 0x0001) pool = strings(xml, p);
    else if (type === 0x0180) {
      resIds = [];
      for (let q = p + 8; q < p + size; q += 4)
        resIds.push(xml.readUInt32LE(q));
    } else if (type === 0x0102) {
      const name = pool[xml.readUInt32LE(p + 20)];
      if (name !== 'manifest') return null;
      const attrStart = p + 16 + xml.readUInt16LE(p + 24);
      const attrSize = xml.readUInt16LE(p + 26);
      const attrCount = xml.readUInt16LE(p + 28);
      let packageName = '';
      let versionCode = -1;
      let versionName = '';
      for (let i = 0; i < attrCount; i++) {
        const a = attrStart + i * attrSize;
        const nameIdx = xml.readUInt32LE(a + 4);
        const raw = xml.readInt32LE(a + 8);
        const dataType = xml[a + 15];
        const data = xml.readUInt32LE(a + 16);
        const value =
          dataType === 0x03 ? pool[data] : raw >= 0 ? pool[raw] : '';
        const id = resIds[nameIdx];
        if (id === VERSION_CODE)
          versionCode = dataType === 0x03 ? Number(value) : data;
        else if (id === VERSION_NAME) versionName = value ?? '';
        else if (pool[nameIdx] === 'package') packageName = value ?? '';
      }
      if (!packageName || versionCode < 0) return null;
      return { packageName, versionCode, versionName };
    }
    p += size;
  }
  return null;
}

/** The APK's own description of itself, or null when it is not an APK. */
export function apkInfo(apk: Buffer): ApkInfo | null {
  try {
    const xml = zipEntry(apk, 'AndroidManifest.xml');
    return xml ? manifestInfo(xml) : null;
  } catch {
    return null;
  }
}
