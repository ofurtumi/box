// Assembles the static site in dist/: upload that folder to any web host.
import { cp, mkdir, rm } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

process.chdir(fileURLToPath(new URL('.', import.meta.url)));
await rm('dist', { recursive: true, force: true });
await cp('web', 'dist', { recursive: true });
await mkdir('dist/scad');
for (const name of ['hinge.scad', 'deckbox.scad']) await cp(name, `dist/scad/${name}`);
console.log('built dist/');
