// Runs OpenSCAD (WebAssembly) on deckbox.scad and posts back binary STLs.
//   in:  { id, parts: [name], params: { scadVariable: value } }
//   out: { id, part, stl } per part, then { id, done: true } or { id, error }
import OpenSCAD from './vendor/openscad.js';

const SOURCES = ['hinge.scad', 'deckbox.scad'];

// Deployed builds keep the sources in ./scad, the repo keeps them one level up.
async function fetchSource(name) {
  for (const base of ['./scad/', '../']) {
    const res = await fetch(base + name);
    if (res.ok) return res.text();
  }
  throw new Error(`could not load ${name}`);
}

const assets = (async () => {
  const [wasm, ...texts] = await Promise.all([
    fetch('./vendor/openscad.wasm').then((r) => r.arrayBuffer()),
    ...SOURCES.map(fetchSource),
  ]);
  return { wasm, texts };
})();

function defines(params) {
  return Object.entries(params).flatMap(([key, value]) => [
    '-D',
    `${key}=${typeof value === 'string' ? JSON.stringify(value) : value}`,
  ]);
}

function explain(log) {
  const text = log.join('\n');
  const assertion = text.match(/failed: "(.*?)"/);
  if (assertion) return assertion[1];
  const error = log.find((line) => line.startsWith('ERROR'));
  return error || 'OpenSCAD failed to build the model';
}

async function render(part, params) {
  const { wasm, texts } = await assets;
  const log = [];
  // callMain can only run once per instance, so each part gets a fresh one.
  const scad = await OpenSCAD({
    noInitialRun: true,
    wasmBinary: wasm,
    print: (line) => log.push(line),
    printErr: (line) => log.push(line),
  });
  SOURCES.forEach((name, i) => scad.FS.writeFile('/' + name, texts[i]));
  let code;
  try {
    code = scad.callMain([
      '/deckbox.scad', '-o', '/out.stl',
      '--backend=manifold', '--export-format=binstl',
      ...defines({ ...params, part }),
    ]);
  } catch (err) {
    code = typeof err.status === 'number' ? err.status : 1;
  }
  if (code !== 0) throw new Error(explain(log));
  return scad.FS.readFile('/out.stl').buffer;
}

self.onmessage = async ({ data: { id, parts, params } }) => {
  try {
    for (const part of parts) {
      const stl = await render(part, params);
      self.postMessage({ id, part, stl }, [stl]);
    }
    self.postMessage({ id, done: true });
  } catch (err) {
    self.postMessage({ id, error: err.message });
  }
};
