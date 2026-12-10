// Prints volume (mm^3) and bounding box of binary STL files.
import { readFileSync } from 'node:fs';

for (const path of process.argv.slice(2)) {
  const data = readFileSync(path);
  const count = data.readUInt32LE(80);
  if (!count) { console.log(`${path}: empty`); continue; }
  const lo = [Infinity, Infinity, Infinity];
  const hi = [-Infinity, -Infinity, -Infinity];
  let volume = 0;
  for (let i = 0; i < count; i++) {
    const v = [];
    for (let j = 0; j < 9; j++) v.push(data.readFloatLE(84 + i * 50 + 12 + j * 4));
    const [ax, ay, az, bx, by, bz, cx, cy, cz] = v;
    volume += ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx);
    for (let j = 0; j < 9; j++) {
      lo[j % 3] = Math.min(lo[j % 3], v[j]);
      hi[j % 3] = Math.max(hi[j % 3], v[j]);
    }
  }
  const box = lo.map((a, k) => `${a.toFixed(2)}..${hi[k].toFixed(2)}`).join(' ');
  console.log(`${path}: volume ${(volume / 6).toFixed(2)} mm^3, bbox ${box}`);
}
