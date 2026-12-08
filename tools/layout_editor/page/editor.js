import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { MoveHistory, applyDraftMoves, sameMoves, squeezeRoom, translateRoom, updateMoves } from './moves.js';

const STOREY_SPACING = 2;
const TILE_SCALE = 0.88;
const EXIT_LIFT = 0.008;
const VIEW_FOV = 45;
const VIEW_SLOPE = Math.tan(THREE.MathUtils.degToRad(VIEW_FOV / 2));
const CLIP_DISTANCE = 100000;
const WATER = 0x417cb0;
const BUILDING = 0xb1916e;
const CAVERN = 0x505962;
const DRAG_THRESHOLD = 4;
const MAPEDIT_FILL = 0xff36c9;
const EXIT_STYLES = {
  touching: { color: 0xd9e6d9, order: 3 },
  distant: { color: 0xff9a4f, order: 4, dashed: true },
  joined: { color: 0x68f7a5, order: 5 },
  broken: { color: 0xff4b55, order: 6, dashed: true },
};
const CARDINAL_OFFSETS = { n: [0, -1], e: [1, 0], s: [0, 1], w: [-1, 0] };
const ARROW_OFFSETS = { ArrowUp: [0, 1], ArrowRight: [1, 0], ArrowDown: [0, -1], ArrowLeft: [-1, 0] };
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
const snapSelect = $('snap');
const resetButton = $('reset');
const checkStatus = $('check-status');
const checkResult = $('check-result');
const draftState = $('draft-state');
const draftMissing = $('draft-missing');
const saveDraftButton = $('save-draft');
const draftDialog = $('draft-dialog');
const draftForm = $('draft-form');
const draftList = $('draft-list');
const mapeditList = $('mapedit-list');
const pageTitle = document.title;
const selectionBox = $('selection-box');
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x10191c);
const tileGeometry = new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2);
const raycaster = new THREE.Raycaster();
const storeyPlane = new THREE.Plane(new THREE.Vector3(0, 1, 0));
const orbitDirection = new THREE.Vector3(0.65, 1, 0.9).normalize();
const floors = new Map();
const selectionDrawing = new THREE.Group();
scene.add(selectionDrawing);
let storeys = [];
let activeStorey;
let view;
let originals;
let roomsByKey;
let neighbors;
let moves;
let history;
let selection = new Set();
let gesture;
let report;
let checkTimer;
let checkRequest;
let renderer;
let camera;
let controls;
let isTopView = true;
let pointer;
let framePending = false;
let renderPending = false;
let openRequest;
let draftListRequest;
let drafts = [];
let savedDraft;
let savedMoves = new Map();
let missingDraftKeys = [];
let activeMapedit;

function showStatus(message, error = false) {
  status.textContent = message;
  status.hidden = !message;
  status.classList.toggle('error', error);
}

async function requestJson(url, options, fallback) {
  const response = await fetch(url, options);
  const result = await response.json();
  if (!response.ok) throw new Error(result.error || fallback);
  return result;
}

function hasUnsavedMoves() {
  return moves && !sameMoves(moves, savedMoves);
}

function warnBeforeUnload(event) {
  event.preventDefault();
  event.returnValue = true;
}

function updateDraftState() {
  const unsaved = hasUnsavedMoves();
  const label = [savedDraft?.name, unsaved && 'unsaved'].filter(Boolean).join(' · ');
  if (draftState.textContent !== label) draftState.textContent = label;
  draftState.hidden = !label;
  checkStatus.hidden = !label && !storeys?.length;
  const title = label ? `${label} — ${pageTitle}` : pageTitle;
  if (document.title !== title) document.title = title;
  if (unsaved) window.addEventListener('beforeunload', warnBeforeUnload);
  else window.removeEventListener('beforeunload', warnBeforeUnload);
}

function showMissingDraftKeys(keys) {
  missingDraftKeys = keys;
  draftMissing.textContent = keys.length ? `Could not apply moves for rooms outside this layout: ${keys.join(', ')}` : '';
  draftMissing.hidden = !keys.length;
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
    controls.mouseButtons.MIDDLE = THREE.MOUSE.ROTATE;
    controls.maxPolarAngle = Math.PI / 3;
  }
  controls.addEventListener('change', redraw);
  positionCamera(target, height);
  viewToggle.setAttribute('aria-pressed', String(!top));
  $('north').hidden = !top;
}

function toggleView() {
  finishGesture(false);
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
  const storey = activeStorey;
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

function buildTiles(floor, overlapping) {
  const { group, rooms } = floor;
  const tiles = new THREE.InstancedMesh(tileGeometry, new THREE.MeshBasicMaterial(), rooms.length);
  const outlines = [];
  const handRings = [];
  const mapeditRings = [];
  const overlapRings = [];
  const transform = new THREE.Matrix4();
  const color = new THREE.Color();
  rooms.forEach(({ key, x, y, w, h, terrain, hand, mapedits }, index) => {
    const width = w * TILE_SCALE;
    const depth = h * TILE_SCALE;
    transform.makeScale(width, 1, depth).setPosition(x, 0, -y);
    tiles.setMatrixAt(index, transform);
    const highlighted = activeMapedit && mapedits?.includes(activeMapedit);
    const overlap = overlapping.has(key);
    const fill = highlighted ? MAPEDIT_FILL : overlap ? 0xb32635 : terrainColors.get(terrain) ?? 0x6e7c78;
    tiles.setColorAt(index, color.setHex(fill));
    rectangleSegments(outlines, x, -y, width, depth, 0.002);
    if (hand) rectangleSegments(handRings, x, -y, width * 0.76, depth * 0.76, 0.004);
    if (mapedits?.length) rectangleSegments(mapeditRings, x, -y, width * 0.92, depth * 0.92, 0.006);
    if (highlighted && overlap) rectangleSegments(overlapRings, x, -y, width, depth, 0.009);
  });
  group.add(tiles);
  floor.tiles = tiles;
  addLines(group, outlines, 0x273337, 1);
  addLines(group, handRings, 0xffffff, 2);
  addLines(group, mapeditRings, 0xff65cd, 2);
  addLines(group, overlapRings, 0xff4b55, 2);
}

function addExit(room, key, end, style) {
  const exits = floors.get(room.storey).exits;
  const segment = style === 'joined' ? `${key}:joined` : key;
  if (!exits.has(segment) || EXIT_STYLES[style].order > EXIT_STYLES[exits.get(segment).style].order) {
    exits.set(segment, { style, points: [room.x, EXIT_LIFT, -room.y, ...end] });
  }
}

function exitKey({ from, to, dir }) {
  return JSON.stringify([from, to, dir]);
}

function buildExits() {
  const changes = new Map();
  for (const style of ['broken', 'joined']) {
    for (const way of report?.[style] ?? []) changes.set(exitKey(way), style);
  }
  for (const way of view.exits) {
    const from = roomsByKey.get(way.from);
    const to = roomsByKey.get(way.to);
    const style = changes.get(exitKey(way)) ?? (way.touching ? 'touching' : 'distant');
    if (way.ud || from.storey !== to.storey) {
      const direction = way.ud ? (way.dir === 'u' ? 1 : -1) : Math.sign(to.storey - from.storey);
      for (const [room, sign] of [[from, direction], [to, -direction]]) {
        addExit(room, JSON.stringify([room.key, sign]),
          [room.x, EXIT_LIFT + sign * STOREY_SPACING * 0.42, -room.y - sign * room.h * 0.36], style);
      }
    } else {
      let end = [to.x, EXIT_LIFT, -to.y];
      if (from.x === to.x && from.y === to.y) {
        const [dx, dz] = CARDINAL_OFFSETS[way.dir];
        end = [from.x + dx * from.w / 2, EXIT_LIFT, -from.y + dz * from.h / 2];
      }
      addExit(from, JSON.stringify([from.key, to.key].sort()), end, style);
    }
  }
  for (const { group, exits: segments } of floors.values()) {
    const positions = { touching: [], distant: [], broken: [], joined: [] };
    for (const { points, style } of segments.values()) positions[style].push(...points);
    for (const [style, { color, order, dashed }] of Object.entries(EXIT_STYLES)) {
      addLines(group, positions[style], color, order, dashed);
    }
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

function drawSelection() {
  for (const line of [...selectionDrawing.children]) {
    selectionDrawing.remove(line);
    line.geometry.dispose();
    line.material.dispose();
  }
  const outlines = [];
  for (const key of selection) {
    const { x, y, w, h } = roomsByKey.get(key);
    rectangleSegments(outlines, x, -y, w * TILE_SCALE, h * TILE_SCALE, 0.012);
  }
  if (outlines.length) {
    selectionDrawing.position.y = activeStorey * STOREY_SPACING;
    addLines(selectionDrawing, outlines, 0xffed32, 7);
  }
  redraw();
}

function selectRooms(keys) {
  selection = new Set([...keys].filter((key) => roomsByKey.get(key).storey === activeStorey));
  drawSelection();
}

function updateFloorVisibility() {
  for (const [storey, { group }] of floors) {
    const offset = storey - activeStorey;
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
  }
  for (const button of layerList.children) {
    button.setAttribute('aria-pressed', String(Number(button.value) === activeStorey));
  }
}

function setActiveStorey(storey) {
  if (!floors.has(storey) || storey === activeStorey) return;
  finishGesture(false);
  activeStorey = storey;
  updateFloorVisibility();
  selectRooms(selection);
  followStorey();
}

function followStorey() {
  const height = activeStorey * STOREY_SPACING;
  camera.position.y += height - controls.target.y;
  controls.target.y = height;
  controls.update();
  redraw();
}

function updateLayers() {
  layerList.replaceChildren();
  for (const storey of [...storeys].reverse()) {
    const button = document.createElement('button');
    button.type = 'button';
    button.textContent = storey;
    button.value = storey;
    button.setAttribute('aria-label', `Storey ${storey}`);
    button.addEventListener('click', () => setActiveStorey(storey));
    layerList.append(button);
  }
  $('layout-counts').textContent = `${view.rooms.length} rooms · ${view.exits.length} exits · ${storeys.length} storeys`;
}

function drawMap() {
  clearFloors();
  for (const storey of storeys) {
    const group = new THREE.Group();
    group.position.y = storey * STOREY_SPACING;
    scene.add(group);
    floors.set(storey, { group, rooms: [], exits: new Map() });
  }
  for (const room of roomsByKey.values()) floors.get(room.storey).rooms.push(room);
  const overlapping = new Set(report?.overlaps.flat());
  for (const floor of floors.values()) buildTiles(floor, overlapping);
  buildExits();
  updateFloorVisibility();
  drawSelection();
}

function applyMoves(next, followSelection = false) {
  if (moves === next) return;
  moves = next;
  roomsByKey = new Map(originals);
  for (const [key, move] of moves) roomsByKey.set(key, { ...originals.get(key), ...move });
  const levels = new Set(view.storeys);
  for (const move of moves.values()) levels.add(move.storey);
  const nextStoreys = [...levels].sort((a, b) => a - b);
  if (!storeys || nextStoreys.length !== storeys.length || nextStoreys.some((level, index) => level !== storeys[index])) {
    storeys = nextStoreys;
    updateLayers();
  }
  if (followSelection && selection.size) {
    const selectedLevels = new Set([...selection].map((key) => roomsByKey.get(key).storey));
    if (selectedLevels.size === 1) [activeStorey] = selectedLevels;
  }
  if (!levels.has(activeStorey)) {
    const origin = activeStorey ?? 0;
    activeStorey = storeys.reduce((nearest, level) =>
      Math.abs(level - origin) < Math.abs(nearest - origin) ? level : nearest, storeys[0]);
  }
  selection = new Set([...selection].filter((key) => roomsByKey.get(key).storey === activeStorey));
  if (activeStorey !== undefined) followStorey();
  resetButton.disabled = moves.size === 0;
  updateDraftState();
  scheduleCheck();
  drawMap();
}

function countLabel(count, noun) {
  return `${count} ${noun}${count === 1 ? '' : 's'}`;
}

function renderMapedits() {
  const tickets = new Map();
  for (const { key, mapedits } of view.rooms) {
    for (const ticket of mapedits ?? []) {
      if (!tickets.has(ticket)) tickets.set(ticket, new Set());
      tickets.get(ticket).add(key);
    }
  }
  const rows = [...tickets].sort(([first], [second]) => first.localeCompare(second, undefined, { numeric: true }));
  mapeditList.replaceChildren();
  for (const [ticket, keys] of rows) {
    const item = document.createElement('li');
    const button = document.createElement('button');
    const heading = document.createElement('strong');
    const details = document.createElement('span');
    const title = view.mapedit_titles?.[ticket];
    button.type = 'button';
    button.className = 'mapedit-button';
    button.value = ticket;
    button.setAttribute('aria-pressed', 'false');
    heading.textContent = ticket;
    details.className = 'row-details';
    details.textContent = title ? `${title} · ${countLabel(keys.size, 'room')}` : countLabel(keys.size, 'room');
    button.append(heading, details);
    button.addEventListener('click', () => highlightMapedit(ticket, keys));
    item.append(button);
    mapeditList.append(item);
  }
  $('mapedit-list-status').hidden = rows.length > 0;
  $('mapedits').hidden = false;
}

function highlightMapedit(ticket, keys) {
  finishGesture(false);
  activeMapedit = activeMapedit === ticket ? undefined : ticket;
  for (const button of mapeditList.querySelectorAll('button')) {
    button.setAttribute('aria-pressed', String(button.value === activeMapedit));
  }
  if (activeMapedit) {
    const rooms = [...keys].map((key) => roomsByKey.get(key));
    setActiveStorey(rooms[0].storey);
    fitView(rooms.filter((room) => room.storey === activeStorey));
  }
  drawMap();
}

function showLayout(opened, draft) {
  finishGesture(false);
  view = opened;
  originals = new Map(view.rooms.map((room) => [room.key, room]));
  neighbors = new Map(view.rooms.map(({ key }) => [key, []]));
  for (const { from, to, ud } of view.exits) {
    if (ud) continue;
    neighbors.get(from).push(to);
    neighbors.get(to).push(from);
  }
  const restored = applyDraftMoves(originals, draft?.moves ?? []);
  savedDraft = draft;
  savedMoves = restored.moves;
  showMissingDraftKeys(restored.missing);
  history = new MoveHistory(savedMoves);
  activeMapedit = undefined;
  selection.clear();
  activeStorey = undefined;
  storeys = null;
  applyMoves(history.current);

  const { open, frame } = view;
  $('layout-name').textContent = open.name ?? open.id ?? `Box ${open.box.join(', ')}`;
  $('layout-frame').textContent = frame.kind === 'world' ? 'World frame' : `Frame ${frame.id}`;
  $('layout-summary').hidden = false;
  $('layers').hidden = $('legend').hidden = $('edit-tools').hidden = !storeys.length;
  renderMapedits();
  showStatus(storeys.length ? '' : 'This layout contains no rooms.');
  fitView([...roomsByKey.values()]);
}

function showCheckStatus(message, error = false) {
  checkResult.textContent = message ? `${moves.size} moved, ${message}` : '';
  checkResult.classList.toggle('error', error);
}

function scheduleCheck() {
  clearTimeout(checkTimer);
  checkRequest?.abort();
  report = undefined;
  if (!storeys.length && !savedDraft) {
    showCheckStatus('');
    return;
  }
  const request = new AbortController();
  checkRequest = request;
  showCheckStatus('checking…');
  checkTimer = setTimeout(async () => {
    try {
      const result = await requestJson('/api/check', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ open: view.open.requested, moves: [...moves.values()] }),
        signal: request.signal,
      }, 'Unable to check the layout.');
      if (request.signal.aborted) return;
      report = result;
      showCheckStatus(`${report.overlaps.length} overlaps, ${report.broken.length} broken, ${report.joined.length} joined`);
      drawMap();
    } catch (error) {
      if (!request.signal.aborted) showCheckStatus(`check failed (${error.message})`, true);
    }
  }, 250);
}

async function openLayout(event) {
  event.preventDefault();
  const field = $('open-name');
  const name = field.value.trim();
  if (!name) {
    showStatus('Enter a space, area, or box to open.', true);
    return;
  }
  if (await openPlace(name) && document.activeElement === field && field.value.trim() === name) canvas.focus();
}

async function openPlace(place, draftName) {
  openRequest?.abort();
  const request = new AbortController();
  openRequest = request;
  saveDraftButton.disabled = true;
  showStatus(`Opening ${draftName ?? place}…`);
  try {
    const options = { signal: request.signal };
    const draft = draftName ? await requestJson(
      `/api/drafts/${encodeURIComponent(draftName)}`, options, 'Unable to open the draft.') : undefined;
    const name = draft?.open ?? place;
    const opened = await requestJson(`/api/open?${new URLSearchParams({ name })}`, options, 'Unable to open the layout.');
    if (request.signal.aborted) return false;
    finishGesture(false);
    if (hasUnsavedMoves() && !window.confirm('Discard unsaved moves and open another layout?')) {
      showStatus('');
      return false;
    }
    showLayout(opened, draft);
    if (draft) $('open-name').value = draft.open;
    return true;
  } catch (error) {
    if (!request.signal.aborted) showStatus(error.message, true);
    return false;
  } finally {
    if (openRequest === request) {
      openRequest = undefined;
      saveDraftButton.disabled = !view;
    }
  }
}

function renderDrafts() {
  draftList.replaceChildren();
  for (const draft of drafts) {
    const item = document.createElement('li');
    const description = document.createElement('div');
    const heading = document.createElement('strong');
    const details = document.createElement('span');
    const actions = document.createElement('div');
    const button = document.createElement('button');
    const exportButton = document.createElement('button');
    item.className = 'draft-row';
    heading.textContent = draft.name;
    details.className = 'row-details';
    details.textContent = `${draft.open} · ${countLabel(draft.moves, 'move')}`;
    button.type = 'button';
    button.textContent = 'Open';
    button.setAttribute('aria-label', `Open draft ${draft.name}`);
    button.addEventListener('click', async () => {
      if (await openPlace(undefined, draft.name)) canvas.focus();
    });
    actions.className = 'draft-actions';
    exportButton.type = 'button';
    exportButton.textContent = 'Export for bake';
    exportButton.setAttribute('aria-label', `Export draft ${draft.name} for bake`);
    exportButton.disabled = draft.moves === 0;
    exportButton.addEventListener('click', () => exportSavedDraft(draft.name, exportButton));
    description.append(heading, details);
    actions.append(button, exportButton);
    item.append(description, actions);
    draftList.append(item);
  }
}

async function exportSavedDraft(name, button) {
  const message = $('draft-export-status');
  const details = $('draft-export-details');
  button.disabled = true;
  message.textContent = `Exporting ${name}…`;
  message.classList.remove('error');
  details.hidden = true;
  try {
    const result = await requestJson(`/api/export/${encodeURIComponent(name)}`, { method: 'POST' }, 'Unable to export the draft.');
    message.textContent = `Exported ${countLabel(result.lines.length, 'room')} to ${result.path}. Preview overlay at ${result.overlay}.`;
    details.querySelector('pre').textContent = JSON.stringify(result.lines, null, 2);
    details.hidden = false;
  } catch (error) {
    message.textContent = error.message;
    message.classList.add('error');
  } finally {
    button.disabled = false;
  }
}

async function refreshDrafts() {
  draftListRequest?.abort();
  const request = new AbortController();
  draftListRequest = request;
  const message = $('draft-list-status');
  message.textContent = 'Loading drafts…';
  message.classList.remove('error');
  try {
    const saved = await requestJson('/api/drafts', { signal: request.signal }, 'Unable to list drafts.');
    if (request.signal.aborted) return;
    drafts = saved;
    renderDrafts();
    message.textContent = drafts.length ? '' : 'No saved drafts.';
  } catch (error) {
    if (request.signal.aborted) return;
    message.textContent = error.message;
    message.classList.add('error');
  }
}

function openSaveDraft() {
  finishGesture(false);
  $('draft-name').value = savedDraft?.name ?? '';
  $('draft-note').value = savedDraft?.note ?? '';
  $('draft-words').value = savedDraft?.words ?? '';
  $('draft-save-status').hidden = true;
  draftDialog.showModal();
  $('draft-name').focus();
}

async function saveDraft(event) {
  event.preventDefault();
  const name = $('draft-name').value;
  if (name !== savedDraft?.name && drafts.some((draft) => draft.name === name) &&
      !window.confirm(`Replace the saved draft "${name}"?`)) return;
  if (name === savedDraft?.name && missingDraftKeys.length &&
      !window.confirm(`Save "${name}" without the moves for the missing rooms?`)) return;
  const message = $('draft-save-status');
  message.textContent = 'Saving…';
  message.classList.remove('error');
  message.hidden = false;
  const snapshot = moves;
  for (const field of draftForm.elements) field.disabled = true;
  try {
    savedDraft = await requestJson(`/api/drafts/${encodeURIComponent(name)}`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        open: view.open.requested,
        frame: view.frame,
        note: $('draft-note').value,
        words: $('draft-words').value,
        moves: [...snapshot.values()],
      }),
    }, 'Unable to save the draft.');
    savedMoves = snapshot;
    showMissingDraftKeys([]);
    updateDraftState();
    draftDialog.close();
    refreshDrafts();
  } catch (error) {
    message.textContent = error.message;
    message.classList.add('error');
  } finally {
    for (const field of draftForm.elements) field.disabled = false;
  }
}

function canvasPoint(event) {
  const bounds = canvas.getBoundingClientRect();
  return { x: event.clientX - bounds.left, y: event.clientY - bounds.top, width: bounds.width, height: bounds.height };
}

function aimRay({ x, y, width, height }) {
  camera.updateMatrixWorld();
  raycaster.setFromCamera({ x: x / width * 2 - 1, y: 1 - y / height * 2 }, camera);
}

function roomAt(point) {
  const floor = floors.get(activeStorey);
  if (!floor?.rooms.length || point.x < 0 || point.y < 0 || point.x >= point.width || point.y >= point.height) return;
  aimRay(point);
  floor.tiles.updateWorldMatrix(true, false);
  const hit = raycaster.intersectObject(floor.tiles)[0];
  if (hit) return floor.rooms[hit.instanceId];
}

function pointOnStorey(point) {
  aimRay(point);
  storeyPlane.constant = -activeStorey * STOREY_SPACING;
  return raycaster.ray.intersectPlane(storeyPlane, new THREE.Vector3());
}

function updateHover() {
  if (!pointer || gesture) {
    roomLabel.hidden = true;
    return;
  }
  const point = canvasPoint(pointer);
  const room = roomAt(point);
  roomLabel.hidden = !room;
  if (!room) return;
  const { x, y, width, height } = point;
  $('room-name').textContent = room.name || 'Unnamed room';
  $('room-where').textContent = `${room.key} · x ${room.x}, y ${room.y} · storey ${room.storey} · ${room.w} × ${room.h}`;
  const tickets = $('room-mapedits');
  tickets.textContent = room.mapedits?.join(', ') ?? '';
  tickets.hidden = !tickets.textContent;
  roomLabel.style.left = `${Math.max(4, Math.min(x + 14, width - roomLabel.offsetWidth - 4))}px`;
  roomLabel.style.top = `${Math.max(4, Math.min(y + 14, height - roomLabel.offsetHeight - 4))}px`;
}

function snapStep() {
  return view.frame.grid * Number(snapSelect.value);
}

function editSelection(change) {
  const changed = [...selection].map((key) => change(roomsByKey.get(key)));
  applyMoves(history.commit(updateMoves(originals, moves, changed)), true);
}

function selectRun() {
  const keys = new Set(selection);
  for (const key of keys) {
    for (const neighbor of neighbors.get(key)) {
      if (roomsByKey.get(neighbor).storey === activeStorey) keys.add(neighbor);
    }
  }
  selectRooms(keys);
}

function beginGesture(event) {
  if (gesture) {
    event.stopImmediatePropagation();
    return;
  }
  if (!floors.has(activeStorey) || event.button !== 0 || !event.isPrimary) return;
  event.stopImmediatePropagation();
  event.preventDefault();
  canvas.focus({ preventScroll: true });
  canvas.setPointerCapture(event.pointerId);
  controls.enabled = false;
  roomLabel.hidden = true;
  const start = canvasPoint(event);
  const room = roomAt(start);
  const canMove = room && (!event.shiftKey || selection.has(room.key));
  const anchor = canMove ? pointOnStorey(start) : null;
  gesture = { id: event.pointerId, start, room, anchor, shift: event.shiftKey, dragged: false };
}

function boxBounds(start, end) {
  return {
    left: Math.min(start.x, end.x), right: Math.max(start.x, end.x),
    top: Math.min(start.y, end.y), bottom: Math.max(start.y, end.y),
  };
}

function extendGesture(event) {
  const end = canvasPoint(event);
  end.x = Math.min(end.width, Math.max(0, end.x));
  end.y = Math.min(end.height, Math.max(0, end.y));
  const { start, room, anchor } = gesture;
  if (!gesture.dragged) {
    if (Math.hypot(end.x - start.x, end.y - start.y) < DRAG_THRESHOLD) return;
    gesture.dragged = true;
    if (anchor) {
      if (!selection.has(room.key)) selectRooms([room.key]);
      gesture.rooms = [...selection].map((key) => roomsByKey.get(key));
    }
  }
  if (gesture.rooms) {
    const target = pointOnStorey(end);
    if (!target) return;
    const dx = target.x - anchor.x;
    const dy = anchor.z - target.z;
    const step = snapStep();
    const changed = dx || dy ? gesture.rooms.map((item) => translateRoom(item, dx, dy, step)) : gesture.rooms;
    applyMoves(updateMoves(originals, moves, changed));
  } else if (!room) {
    const { left, right, top, bottom } = boxBounds(start, end);
    Object.assign(selectionBox.style, {
      left: `${left}px`, top: `${top}px`, width: `${right - left}px`, height: `${bottom - top}px`,
    });
    selectionBox.hidden = false;
    gesture.end = end;
  }
}

function selectBox(start, end) {
  const { left, right, top, bottom } = boxBounds(start, end);
  const point = new THREE.Vector3();
  const keys = [];
  camera.updateMatrixWorld();
  for (const room of floors.get(activeStorey).rooms) {
    point.set(room.x, activeStorey * STOREY_SPACING, -room.y).project(camera);
    const x = (point.x + 1) * end.width / 2;
    const y = (1 - point.y) * end.height / 2;
    if (point.z >= -1 && point.z <= 1 && x >= left && x <= right && y >= top && y <= bottom) keys.push(room.key);
  }
  selectRooms(keys);
}

function finishGesture(commit) {
  if (!gesture) return;
  const { id, room, rooms, start, end, shift, dragged } = gesture;
  gesture = undefined;
  controls.enabled = true;
  selectionBox.hidden = true;
  if (canvas.hasPointerCapture(id)) canvas.releasePointerCapture(id);
  if (!commit) {
    applyMoves(history.current);
  } else if (rooms) {
    applyMoves(history.commit(moves));
  } else if (end) {
    selectBox(start, end);
  } else if (!dragged && room && shift) {
    if (!selection.delete(room.key)) selection.add(room.key);
    drawSelection();
  } else if (!dragged) {
    selectRooms(room ? [room.key] : []);
  }
  scheduleFrame();
}

function useShortcuts(event) {
  if (event.defaultPrevented || event.altKey || draftDialog.open ||
      event.target.closest?.('input, textarea, select, [contenteditable]')) return;
  const key = event.key.toLowerCase();
  const modified = event.ctrlKey || event.metaKey;
  if (!modified && key === 't') {
    if (!event.repeat) toggleView();
  } else if (activeStorey === undefined) {
    return;
  } else if (modified && key === 'z') {
    finishGesture(false);
    applyMoves(event.shiftKey ? history.redo() : history.undo(), true);
  } else if (key === 'pageup' || key === 'pagedown') {
    const direction = key === 'pageup' ? 1 : -1;
    if (event.ctrlKey) {
      finishGesture(false);
      editSelection((room) => ({ ...room, storey: room.storey + direction }));
    } else if (!modified) {
      setActiveStorey(storeys[storeys.indexOf(activeStorey) + direction]);
    } else return;
  } else if (modified) {
    return;
  } else if (key === 'escape') {
    finishGesture(false);
    selectRooms([]);
  } else if (key === 'r') {
    finishGesture(false);
    selectRun();
  } else if (key === '[' || key === ']') {
    finishGesture(false);
    editSelection((room) => squeezeRoom(room, key === '[' ? -1 : 1));
  } else if (key === '1' || key === '2' || key === '4') {
    finishGesture(false);
    snapSelect.value = String(1 / Number(key));
  } else if (Object.hasOwn(ARROW_OFFSETS, event.key)) {
    finishGesture(false);
    const [x, y] = ARROW_OFFSETS[event.key];
    const snap = snapStep();
    const step = event.shiftKey ? view.frame.grid : snap;
    editSelection((room) => translateRoom(room, x * step, y * step, snap));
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
  $('open-name').disabled = viewToggle.disabled = $('refresh-drafts').disabled = true;
}

if (renderer) {
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  setView(true, new THREE.Vector3(), 12);
  new ResizeObserver(resize).observe(viewport);
  $('open-form').addEventListener('submit', openLayout);
  $('refresh-drafts').addEventListener('click', refreshDrafts);
  saveDraftButton.addEventListener('click', openSaveDraft);
  draftForm.addEventListener('submit', saveDraft);
  $('draft-cancel').addEventListener('click', () => draftDialog.close());
  draftDialog.addEventListener('cancel', (event) => {
    if ($('draft-submit').disabled) event.preventDefault();
  });
  refreshDrafts();
  viewToggle.addEventListener('click', toggleView);
  snapSelect.addEventListener('change', () => canvas.focus({ preventScroll: true }));
  resetButton.addEventListener('click', () => {
    finishGesture(false);
    applyMoves(history.commit(new Map()), true);
    canvas.focus({ preventScroll: true });
  });
  document.addEventListener('keydown', useShortcuts);
  canvas.addEventListener('pointerdown', beginGesture, { capture: true });
  canvas.addEventListener('pointermove', (event) => {
    pointer = event;
    if (gesture?.id === event.pointerId) extendGesture(event);
    scheduleFrame();
  });
  canvas.addEventListener('pointerup', (event) => {
    if (gesture?.id !== event.pointerId) return;
    extendGesture(event);
    finishGesture(true);
  });
  canvas.addEventListener('pointercancel', (event) => {
    if (gesture?.id !== event.pointerId) return;
    event.stopImmediatePropagation();
    finishGesture(false);
  }, { capture: true });
  canvas.addEventListener('lostpointercapture', (event) => {
    if (gesture?.id === event.pointerId) finishGesture(false);
  });
  canvas.addEventListener('pointerleave', () => {
    pointer = undefined;
    roomLabel.hidden = true;
  });
}
