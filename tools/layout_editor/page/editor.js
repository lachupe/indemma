import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const STOREY_SPACING = 2;
const TILE_SCALE = 0.88;
const EXIT_LIFT = 0.008;
const VIEW_FOV = 45;
const VIEW_SLOPE = Math.tan(THREE.MathUtils.degToRad(VIEW_FOV / 2));
const CLIP_DISTANCE = 100000;
const WATER = 0x417cb0;
const BUILDING = 0xb1916e;
const CAVERN = 0x505962;
const terrainColors = new Map(Object.entries({
  FOREST: 0x4c8158, BRUSH: 0x4c8158, FIELD: 0x8eab65,
  HILLS: 0x986c53, MOUNTAINS: 0x7f888e,
  WATER, SHALLOW: WATER, RAPIDS: WATER, UNDERWATER: WATER, SWAMP: WATER,
  CITY: BUILDING, INDOORS: BUILDING, CAVERN, TUNNEL: CAVERN, ROAD: 0xc4ac72,
}));

const $ = (id) => document.getElementById(id);
const canvas = $('map');
const viewport = $('map-view');
const status = $('status');
const roomLabel = $('room-label');
const viewToggle = $('view-toggle');
const layerList = $('layer-list');
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x10191c);
const tileGeometry = new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2);
const raycaster = new THREE.Raycaster();
const orbitDirection = new THREE.Vector3(0.65, 1, 0.9).normalize();
const floors = new Map();
let storeys = [];
let activeIndex = -1;
let renderer;
let camera;
let controls;
let isTopView = true;
let pointer;
let framePending = false;
let renderPending = false;
let openRequest;

function showStatus(message, error = false) {
  status.textContent = message;
  status.hidden = !message;
  status.classList.toggle('error', error);
}

function frame() {
  framePending = false;
  if (renderPending) {
    renderPending = false;
    renderer.render(scene, camera);
  }
  updateHover();
}

function scheduleFrame(redraw = false) {
  renderPending ||= redraw;
  if (!framePending) {
    framePending = true;
    requestAnimationFrame(frame);
  }
}

function redraw() {
  scheduleFrame(true);
}

function aspectRatio() {
  return Math.max(viewport.clientWidth, 1) / Math.max(viewport.clientHeight, 1);
}

function updateProjection() {
  const aspect = aspectRatio();
  if (isTopView) {
    camera.left = -aspect / 2;
    camera.right = aspect / 2;
  } else {
    camera.aspect = aspect;
  }
  camera.updateProjectionMatrix();
}

function positionCamera(target, viewHeight) {
  controls.target.copy(target);
  camera.position.copy(target);
  if (isTopView) {
    camera.position.y += 12;
    camera.zoom = 1 / viewHeight;
  } else {
    camera.position.addScaledVector(orbitDirection, viewHeight / (2 * VIEW_SLOPE));
  }
  updateProjection();
  controls.update();
  redraw();
}

function setView(top, target, height) {
  controls?.dispose();
  isTopView = top;
  if (top) {
    camera = new THREE.OrthographicCamera(-0.5, 0.5, 0.5, -0.5, 0.05, CLIP_DISTANCE);
    camera.up.set(0, 0, -1);
  } else {
    camera = new THREE.PerspectiveCamera(VIEW_FOV, 1, 0.05, CLIP_DISTANCE);
  }
  camera.position.set(0, 12, 0);
  controls = new OrbitControls(camera, canvas);
  controls.enableRotate = !top;
  controls.screenSpacePanning = top;
  controls.maxDistance = CLIP_DISTANCE / 2;
  controls.minDistance = 0.12;
  controls.maxZoom = 16;
  controls.minZoom = 2 / CLIP_DISTANCE;
  if (top) {
    controls.mouseButtons.LEFT = THREE.MOUSE.PAN;
    controls.touches.ONE = THREE.TOUCH.PAN;
  } else {
    controls.maxPolarAngle = Math.PI / 2 - 0.08;
  }
  controls.addEventListener('change', redraw);
  positionCamera(target, height);
  viewToggle.setAttribute('aria-pressed', String(!top));
  $('north').hidden = !top;
}

function toggleView() {
  const target = controls.target.clone();
  const distance = camera.position.distanceTo(target);
  if (!isTopView) orbitDirection.subVectors(camera.position, target).normalize();
  setView(!isTopView, target, isTopView ? 1 / camera.zoom : distance * 2 * VIEW_SLOPE);
}

function fitView(rooms) {
  if (!rooms.length) return;
  const bounds = new THREE.Box3();
  const point = new THREE.Vector3();
  for (const { x, y, w, h } of rooms) {
    bounds.expandByPoint(point.set(x - w / 2, 0, -y - h / 2));
    bounds.expandByPoint(point.set(x + w / 2, 0, -y + h / 2));
  }
  const size = bounds.getSize(new THREE.Vector3());
  const target = bounds.getCenter(point);
  const storey = storeys[activeIndex];
  target.y = storey * STOREY_SPACING;
  const aspect = aspectRatio();
  const hasGhost = floors.has(storey + 1) || floors.has(storey - 1);
  const radius = Math.hypot(size.x / 2, size.z / 2, hasGhost ? STOREY_SPACING : 0);
  const limitingSlope = VIEW_SLOPE * Math.min(aspect, 1);
  const height = isTopView ? Math.max(size.x / aspect, size.z) :
    2 * radius * VIEW_SLOPE / Math.sin(Math.atan(limitingSlope));
  positionCamera(target, Math.max(height * 1.24, 0.25));
}

function rectangleSegments(positions, x, z, width, depth, height) {
  const left = x - width / 2;
  const right = x + width / 2;
  const north = z - depth / 2;
  const south = z + depth / 2;
  positions.push(left, height, north, right, height, north, right, height, north, right, height, south,
    right, height, south, left, height, south, left, height, south, left, height, north);
}

function addLines(group, positions, color, order, dashed = false) {
  if (!positions.length) return;
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  let material;
  if (dashed) {
    const distances = [];
    for (let i = 0; i < positions.length; i += 6) {
      distances.push(0, Math.hypot(positions[i + 3] - positions[i],
        positions[i + 4] - positions[i + 1], positions[i + 5] - positions[i + 2]));
    }
    geometry.setAttribute('lineDistance', new THREE.Float32BufferAttribute(distances, 1));
    material = new THREE.LineDashedMaterial({ color, dashSize: 0.13, gapSize: 0.09 });
  } else {
    material = new THREE.LineBasicMaterial({ color });
  }
  const lines = new THREE.LineSegments(geometry, material);
  lines.renderOrder = order;
  group.add(lines);
}

function buildTiles(floor) {
  const { group, rooms } = floor;
  const tiles = new THREE.InstancedMesh(tileGeometry, new THREE.MeshBasicMaterial(), rooms.length);
  const outlines = [];
  const handRings = [];
  const mapeditRings = [];
  const transform = new THREE.Matrix4();
  const color = new THREE.Color();
  rooms.forEach(({ x, y, w, h, terrain, hand, mapedits }, index) => {
    const width = w * TILE_SCALE;
    const depth = h * TILE_SCALE;
    transform.makeScale(width, 1, depth).setPosition(x, 0, -y);
    tiles.setMatrixAt(index, transform);
    tiles.setColorAt(index, color.setHex(terrainColors.get(terrain) ?? 0x6e7c78));
    rectangleSegments(outlines, x, -y, width, depth, 0.002);
    if (hand) rectangleSegments(handRings, x, -y, width * 0.76, depth * 0.76, 0.004);
    if (mapedits?.length) rectangleSegments(mapeditRings, x, -y, width * 0.92, depth * 0.92, 0.006);
  });
  group.add(tiles);
  floor.tiles = tiles;
  addLines(group, outlines, 0x273337, 1);
  addLines(group, handRings, 0xffffff, 2);
  addLines(group, mapeditRings, 0xff65cd, 2);
}

function addExit(room, key, end, touching) {
  const exits = floors.get(room.storey).exits;
  if (!exits.has(key) || !touching) {
    exits.set(key, { touching, points: [room.x, EXIT_LIFT, -room.y, ...end] });
  }
}

function buildExits(exits, byKey) {
  for (const way of exits) {
    const from = byKey.get(way.from);
    const to = byKey.get(way.to);
    if (way.ud || from.storey !== to.storey) {
      const direction = way.ud ? (way.dir === 'u' ? 1 : -1) : Math.sign(to.storey - from.storey);
      for (const [room, sign] of [[from, direction], [to, -direction]]) {
        addExit(room, JSON.stringify([room.key, sign]),
          [room.x, EXIT_LIFT + sign * STOREY_SPACING * 0.42, -room.y], way.touching);
      }
    } else {
      addExit(from, JSON.stringify([from.key, to.key].sort()), [to.x, EXIT_LIFT, -to.y], way.touching);
    }
  }
  for (const { group, exits: segments } of floors.values()) {
    const solid = [];
    const broken = [];
    for (const { points, touching } of segments.values()) (touching ? solid : broken).push(...points);
    addLines(group, solid, 0xd9e6d9, 3);
    addLines(group, broken, 0xff9a4f, 4, true);
    segments.clear();
  }
}

function clearFloors() {
  for (const { group, tiles } of floors.values()) {
    scene.remove(group);
    tiles.dispose();
    for (const object of group.children) {
      if (object !== tiles) object.geometry.dispose();
      object.material.dispose();
    }
  }
  floors.clear();
}

function setActiveStorey(index) {
  if (index < 0 || index >= storeys.length || index === activeIndex) return;
  activeIndex = index;
  const active = storeys[index];
  for (const [storey, { group, button }] of floors) {
    const offset = storey - active;
    const opacity = offset === 0 ? 1 : offset === 1 ? 0.08 : offset === -1 ? 0.2 : 0;
    group.visible = opacity > 0;
    group.renderOrder = offset === 1 ? 1 : 0;
    for (const { material } of group.children) {
      const transparent = opacity < 1;
      if (material.transparent !== transparent) {
        material.transparent = transparent;
        material.needsUpdate = true;
      }
      material.opacity = opacity;
      material.depthWrite = !transparent;
    }
    button.setAttribute('aria-pressed', String(offset === 0));
  }
  const height = active * STOREY_SPACING;
  camera.position.y += height - controls.target.y;
  controls.target.y = height;
  controls.update();
  redraw();
}

function showLayout(view) {
  clearFloors();
  storeys = view.storeys;
  activeIndex = -1;
  layerList.replaceChildren();
  for (let index = storeys.length - 1; index >= 0; index--) {
    const storey = storeys[index];
    const group = new THREE.Group();
    group.position.y = storey * STOREY_SPACING;
    scene.add(group);
    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = storey;
    button.setAttribute('aria-label', `Storey ${storey}`);
    button.addEventListener('click', () => setActiveStorey(index));
    layerList.append(button);
    floors.set(storey, { group, button, rooms: [], exits: new Map() });
  }

  const byKey = new Map();
  for (const room of view.rooms) {
    byKey.set(room.key, room);
    floors.get(room.storey).rooms.push(room);
  }
  for (const floor of floors.values()) buildTiles(floor);
  buildExits(view.exits, byKey);

  const { open, frame } = view;
  $('layout-name').textContent = open.name ?? open.id ?? `Box ${open.box.join(', ')}`;
  $('layout-frame').textContent = frame.kind === 'world' ? 'World frame' : `Frame ${frame.id}`;
  $('layout-counts').textContent = `${view.rooms.length} rooms · ${view.exits.length} exits · ${storeys.length} storeys`;
  $('layout-summary').hidden = false;
  $('layers').hidden = $('legend').hidden = !storeys.length;
  showStatus(storeys.length ? '' : 'This layout contains no rooms.');
  if (storeys.length) {
    const initial = storeys.reduce((nearest, level, index) =>
      Math.abs(level) < Math.abs(storeys[nearest]) ? index : nearest, 0);
    setActiveStorey(initial);
    fitView(view.rooms);
  }
  redraw();
}

async function openLayout(event) {
  event.preventDefault();
  const field = $('open-name');
  const name = field.value.trim();
  if (!name) {
    showStatus('Enter a space, area, or box to open.', true);
    return;
  }
  openRequest?.abort();
  const request = new AbortController();
  openRequest = request;
  showStatus(`Opening ${name}…`);
  try {
    const response = await fetch(`/api/open?${new URLSearchParams({ name })}`, { signal: request.signal });
    const view = await response.json();
    if (!response.ok) throw new Error(view.error || 'Unable to open the layout.');
    if (request.signal.aborted) return;
    showLayout(view);
    if (document.activeElement === field && field.value.trim() === name) canvas.focus();
  } catch (error) {
    if (!request.signal.aborted) showStatus(error.message, true);
  }
}

function updateHover() {
  const floor = floors.get(storeys[activeIndex]);
  const bounds = canvas.getBoundingClientRect();
  const x = pointer ? pointer.clientX - bounds.left : -1;
  const y = pointer ? pointer.clientY - bounds.top : -1;
  if (!floor || x < 0 || y < 0 || x >= bounds.width || y >= bounds.height) {
    roomLabel.hidden = true;
    return;
  }
  raycaster.setFromCamera({ x: x / bounds.width * 2 - 1, y: 1 - y / bounds.height * 2 }, camera);
  const hit = raycaster.intersectObject(floor.tiles)[0];
  roomLabel.hidden = !hit;
  if (!hit) return;
  const room = floor.rooms[hit.instanceId];
  $('room-name').textContent = room.name || 'Unnamed room';
  $('room-where').textContent = `${room.key} · x ${room.x}, y ${room.y} · storey ${room.storey}`;
  roomLabel.style.left = `${Math.max(4, Math.min(x + 14, bounds.width - roomLabel.offsetWidth - 4))}px`;
  roomLabel.style.top = `${Math.max(4, Math.min(y + 14, bounds.height - roomLabel.offsetHeight - 4))}px`;
}

function useShortcuts(event) {
  if (event.defaultPrevented || event.ctrlKey || event.metaKey || event.altKey ||
      event.target.closest?.('input, textarea, select, [contenteditable]')) return;
  if (event.key.toLowerCase() === 't') {
    if (!event.repeat) toggleView();
  } else if (activeIndex >= 0 && (event.key === 'PageUp' || event.key === 'PageDown')) {
    setActiveStorey(activeIndex + (event.key === 'PageUp' ? 1 : -1));
  } else {
    return;
  }
  event.preventDefault();
}

function resize() {
  renderer.setSize(viewport.clientWidth, viewport.clientHeight, false);
  updateProjection();
  redraw();
}

try {
  renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
} catch {
  showStatus('WebGL is required to draw the layout.', true);
  $('open-name').disabled = viewToggle.disabled = true;
}

if (renderer) {
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  setView(true, new THREE.Vector3(), 12);
  new ResizeObserver(resize).observe(viewport);
  $('open-form').addEventListener('submit', openLayout);
  viewToggle.addEventListener('click', toggleView);
  document.addEventListener('keydown', useShortcuts);
  canvas.addEventListener('pointermove', (event) => {
    pointer = event;
    scheduleFrame();
  });
  canvas.addEventListener('pointerleave', () => {
    pointer = undefined;
    roomLabel.hidden = true;
  });
}
