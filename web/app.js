import * as THREE from 'three';
import { OrbitControls } from './vendor/OrbitControls.js';

const DEFAULTS = {
  // 'size' is a plain box by inside dimensions, 'mtg' sizes it from a card count.
  mode: 'size',
  size_w: 33,
  size_l: 138,
  size_h: 93.5,
  compartments: 2,
  cards: 50,
  card_t: 0.66,
  card_w: 68,
  card_h: 93.5,
  pouch_on: false,
  pouch_len: 30,
  side_ribs: true,
  open: 0,
};

// The hinge block is 25 mm wide and the side walls are 2 mm each.
const MIN_STACK = 21;
// Wall between compartments, same as `divider` in deckbox.scad.
const DIVIDER = 2;
const BED = 256;

const form = document.getElementById('controls');
const statusEl = document.getElementById('status');
const statsEl = document.getElementById('stats');
const state = { ...DEFAULTS, ...readHash() };

// ------------------------------------------------------------------ state

function readHash() {
  const out = {};
  for (const [key, raw] of new URLSearchParams(location.hash.slice(1))) {
    if (!(key in DEFAULTS)) continue;
    if (key === 'mode') out.mode = raw === 'mtg' ? 'mtg' : 'size';
    else if (typeof DEFAULTS[key] === 'boolean') out[key] = raw === '1';
    else if (Number.isFinite(Number(raw))) out[key] = Number(raw);
  }
  return out;
}

function writeHash() {
  const query = new URLSearchParams();
  for (const [key, value] of Object.entries(state)) {
    if (key === 'open' || value === DEFAULTS[key]) continue;
    query.set(key, typeof value === 'boolean' ? (value ? '1' : '0') : value);
  }
  history.replaceState(null, '', query.size ? '#' + query : location.pathname + location.search);
}

function scadParams() {
  if (state.mode === 'size') {
    const n = state.compartments;
    return {
      compartments: n,
      inside_width: state.size_w,
      card_w: (state.size_l - (n - 1) * DIVIDER) / n,
      card_h: state.size_h,
      pouch: 0,
      side_ribs: state.side_ribs,
    };
  }
  return {
    compartments: state.compartments,
    cards: state.cards,
    card_t: state.card_t,
    card_w: state.card_w,
    card_h: state.card_h,
    pouch: state.pouch_on ? state.pouch_len : 0,
    side_ribs: state.side_ribs,
  };
}

// Carries the current card box over as plain dimensions, so switching to the
// size tab does not change the box.
function sizeFromCards() {
  const n = state.compartments;
  state.size_w = Math.round(state.cards * state.card_t * 100) / 100;
  state.size_l = n * state.card_w + (n - 1) * DIVIDER
    + (state.pouch_on ? state.pouch_len + DIVIDER : 0);
  state.size_h = state.card_h;
}

function minCards() {
  return Math.ceil(MIN_STACK / state.card_t);
}

function syncForm() {
  const cards = form.elements.cards;
  cards.min = minCards();
  cards.max = Math.max(120, minCards() + 40);
  state.cards = Math.min(Math.max(state.cards, Number(cards.min)), Number(cards.max));

  for (const el of form.elements) {
    if (!(el.name in state)) continue;
    if (el.type === 'checkbox') el.checked = state[el.name];
    else el.value = state[el.name];
  }
  syncSleeve();

  for (const out of form.querySelectorAll('output')) {
    out.textContent = state[out.dataset.for] + (out.dataset.unit || '');
  }
  for (const tab of form.querySelectorAll('[data-mode]')) {
    tab.setAttribute('aria-selected', tab.dataset.mode === state.mode);
  }
  for (const el of form.querySelectorAll('[data-panel]')) {
    el.hidden = el.dataset.panel !== state.mode;
  }
  document.getElementById('pouch-row').hidden = state.mode !== 'mtg' || !state.pouch_on;
}

// A sleeve preset is a card thickness plus the slot size that fits that card.
function syncSleeve() {
  const sleeve = form.elements.sleeve;
  const preset = [...sleeve.options].find((o) =>
    Number(o.value) === state.card_t
    && Number(o.dataset.w) === state.card_w
    && Number(o.dataset.h) === state.card_h);
  sleeve.value = preset ? preset.value : 'custom';
}

for (const tab of form.querySelectorAll('[data-mode]')) {
  tab.addEventListener('click', () => {
    if (tab.dataset.mode === state.mode) return;
    if (tab.dataset.mode === 'size') sizeFromCards();
    state.mode = tab.dataset.mode;
    syncForm();
    writeHash();
    scheduleRender();
  });
}

form.addEventListener('input', (event) => {
  const el = event.target;
  if (el.name === 'sleeve') {
    if (el.value !== 'custom') {
      const option = el.selectedOptions[0];
      state.card_t = Number(option.value);
      state.card_w = Number(option.dataset.w);
      state.card_h = Number(option.dataset.h);
    }
  } else if (el.type === 'checkbox') {
    state[el.name] = el.checked;
  } else if (el.value !== '' && Number.isFinite(Number(el.value))) {
    state[el.name] = Number(el.value);
  } else {
    return;
  }
  // Typing in a number field should not be overwritten mid-edit.
  if (el.type !== 'number') syncForm();
  else syncSleeve();
  if (el.name === 'open') return setLidAngle();
  writeHash();
  scheduleRender();
});

form.addEventListener('change', syncForm);

document.getElementById('reset').addEventListener('click', () => {
  Object.assign(state, DEFAULTS);
  syncForm();
  setLidAngle();
  writeHash();
  scheduleRender();
});

// ----------------------------------------------------------------- viewer

const viewer = document.getElementById('viewer');
const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
renderer.setPixelRatio(window.devicePixelRatio);
viewer.appendChild(renderer.domElement);

const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(35, 1, 1, 5000);
camera.up.set(0, 0, 1);
camera.position.set(260, -260, 190);
const controls = new OrbitControls(camera, renderer.domElement);
controls.addEventListener('change', draw);

scene.add(new THREE.HemisphereLight(0xffffff, 0x8a8478, 1.6));
const key = new THREE.DirectionalLight(0xffffff, 1.8);
key.position.set(1, -1.5, 2);
scene.add(key);
const fill = new THREE.DirectionalLight(0xffffff, 0.6);
fill.position.set(-2, 1, 0.5);
scene.add(fill);

const COLORS = { bottom: 0x4f82b5, top: 0xd08a45, clip: 0x8fbf4a };
const model = new THREE.Group();
const lid = new THREE.Group();
model.add(lid);
scene.add(model);
const meshes = {};
let framedSize = null;

function draw() {
  renderer.render(scene, camera);
}

function resize() {
  const { clientWidth: w, clientHeight: h } = viewer;
  renderer.setSize(w, h);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
  draw();
}
new ResizeObserver(resize).observe(viewer);

function stlGeometry(buffer) {
  const view = new DataView(buffer);
  const count = view.getUint32(80, true);
  const positions = new Float32Array(count * 9);
  for (let i = 0; i < count; i++) {
    const offset = 84 + i * 50 + 12;
    for (let j = 0; j < 9; j++) positions[i * 9 + j] = view.getFloat32(offset + j * 4, true);
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  geometry.computeVertexNormals();
  geometry.computeBoundingBox();
  return geometry;
}

function setPart(name, buffer) {
  const old = meshes[name];
  if (old) {
    old.parent.remove(old);
    old.traverse((o) => o.geometry && o.geometry.dispose());
  }
  const geometry = stlGeometry(buffer);
  const mesh = new THREE.Mesh(
    geometry,
    new THREE.MeshStandardMaterial({ color: COLORS[name], roughness: 0.65, metalness: 0.05, flatShading: true }),
  );
  const edges = new THREE.LineSegments(
    new THREE.EdgesGeometry(geometry, 25),
    new THREE.LineBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.25 }),
  );
  mesh.add(edges);
  meshes[name] = mesh;
  (name === 'bottom' ? model : lid).add(mesh);
}

// The lid and clip swing around the hinge screw: on the seam (z = 0), one
// knuckle radius (5 mm) in from the outermost point of the hinge.
function setLidAngle() {
  if (!meshes.bottom) return;
  const pivotY = meshes.bottom.geometry.boundingBox.max.y - 5;
  lid.position.set(0, pivotY, 0);
  lid.rotation.x = THREE.MathUtils.degToRad(-state.open);
  for (const name of ['top', 'clip']) meshes[name]?.position.set(0, -pivotY, 0);
  draw();
}

function modelBox() {
  const box = new THREE.Box3();
  for (const name of ['bottom', 'top']) box.union(meshes[name].geometry.boundingBox);
  return box;
}

function frame() {
  const box = modelBox();
  const centre = box.getCenter(new THREE.Vector3());
  const radius = box.getSize(new THREE.Vector3()).length() / 2;
  const direction = camera.position.clone().sub(controls.target).normalize();
  const distance = radius / Math.sin(THREE.MathUtils.degToRad(camera.fov / 2)) * 1.1;
  controls.target.copy(centre);
  camera.position.copy(centre).addScaledVector(direction, distance);
  controls.update();
}

// -------------------------------------------------------------- rendering

let worker = null;
let jobId = 0;
let timer = 0;

function setStatus(text, isError = false) {
  statusEl.textContent = text;
  statusEl.classList.toggle('error', isError);
}

function scheduleRender() {
  clearTimeout(timer);
  timer = setTimeout(renderPreview, 200);
}

function renderPreview() {
  // A new worker drops whatever the old one was still computing.
  worker?.terminate();
  worker = new Worker('worker.js', { type: 'module' });
  const id = ++jobId;
  const pending = {};
  setStatus('Building…');
  worker.onmessage = ({ data }) => {
    if (data.id !== id) return;
    if (data.error) return setStatus(data.error, true);
    if (data.part) pending[data.part.replace('_placed', '')] = data.stl;
    if (!data.done) return;
    for (const [name, buffer] of Object.entries(pending)) setPart(name, buffer);
    setLidAngle();
    const size = modelBox().getSize(new THREE.Vector3());
    if (!framedSize || framedSize.distanceTo(size) > 0.5) { frame(); framedSize = size; }
    showStats();
    setStatus('');
    draw();
  };
  worker.onerror = (event) => setStatus(event.message || 'Could not start the model builder', true);
  worker.postMessage({ id, parts: ['bottom_placed', 'top_placed', 'clip_placed'], params: scadParams() });
}

function showStats() {
  const size = modelBox().getSize(new THREE.Vector3());
  // Wide boxes get two hinge and latch blocks, which shows as two clips.
  const clipBox = meshes.clip.geometry.boundingBox;
  const blocks = clipBox.max.x - clipBox.min.x > 20 ? 2 : 1;
  const rows = [
    state.mode === 'mtg'
      ? ['Holds', `${state.compartments * state.cards} cards`]
      : ['Inside', `${state.size_w} × ${state.size_l} × ${state.size_h} mm`],
    ['Outside', `${size.x.toFixed(1)} × ${size.y.toFixed(1)} × ${size.z.toFixed(1)} mm`],
    ['Hardware', `${blocks * 3} × M3×25 screw and nut`],
    ['Clips to print', `${blocks}`],
  ];
  if (Math.max(size.x, size.y) > BED) rows.push(['Note', `longer than a ${BED} mm print bed`]);
  statsEl.replaceChildren(...rows.flatMap(([term, value]) => {
    const dt = document.createElement('dt');
    const dd = document.createElement('dd');
    dt.textContent = term;
    dd.textContent = value;
    return [dt, dd];
  }));
}

// -------------------------------------------------------------- downloads

function download(button) {
  const part = button.dataset.part;
  const exporter = new Worker('worker.js', { type: 'module' });
  const label = button.textContent;
  button.disabled = true;
  button.textContent = '…';
  const finish = () => {
    exporter.terminate();
    button.disabled = false;
    button.textContent = label;
  };
  exporter.onmessage = ({ data }) => {
    if (data.error) { setStatus(data.error, true); return finish(); }
    if (!data.stl) return;
    const link = document.createElement('a');
    link.href = URL.createObjectURL(new Blob([data.stl], { type: 'model/stl' }));
    link.download = state.mode === 'mtg'
      ? `deckbox-${part}-${state.compartments}x${state.cards}.stl`
      : `box-${part}-${state.size_w}x${state.size_l}x${state.size_h}.stl`;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 1000);
    finish();
  };
  exporter.onerror = (event) => { setStatus(event.message || 'Download failed', true); finish(); };
  exporter.postMessage({ id: 0, parts: [part], params: scadParams() });
}

for (const button of document.querySelectorAll('button[data-part]')) {
  button.addEventListener('click', () => download(button));
}

syncForm();
resize();
renderPreview();
