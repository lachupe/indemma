import assert from 'node:assert/strict';
import { test } from 'node:test';
import { MoveHistory, applyDraftMoves, sameMoves, snap, squeezeRoom, translateRoom, updateMoves } from '../tools/layout_editor/page/moves.js';

const west = Object.freeze({ key: 'west', x: -1, y: 0.5, storey: 0, w: 1, h: 0.5, name: 'West' });
const east = Object.freeze({ key: 'east', x: 0, y: 0.5, storey: 0, w: 1, h: 1 });
const originals = new Map([[west.key, west], [east.key, east]]);

test('translation snaps both coordinates in the selected cell increment', () => {
  assert.equal(snap(-0.2, 1), 0);
  assert.equal(snap(1.51, 1), 2);
  assert.equal(snap(-1.3, 0.5), -1.5);
  assert.equal(snap(2.12, 0.25), 2);
  assert.equal(snap(2.13, 0.25), 2.25);

  const moved = translateRoom(west, -0.28, 0.12, 0.25);
  assert.deepEqual(moved, { ...west, x: -1.25, y: 0.5 });
  assert.deepEqual(translateRoom(moved, 0, -1, 0.25), { ...moved, y: -0.5 });
});

test('squeezing changes each dimension by quarters within the hand size range', () => {
  const narrowed = squeezeRoom(west, -1);
  assert.deepEqual(narrowed, { ...west, w: 0.75, h: 0.25 });
  assert.deepEqual(squeezeRoom(narrowed, -1), { ...west, w: 0.5, h: 0.25 });
  assert.deepEqual(squeezeRoom(narrowed, 1), west);
  assert.deepEqual(squeezeRoom(east, 1), east);
});

test('only changed placements are sent and restoring a room removes its move', () => {
  const empty = new Map();
  assert.equal(updateMoves(originals, empty, [west, east]), empty);
  const changedWest = { ...west, x: -1.25, storey: -1 };
  const changedEast = { ...east, h: 0.75 };
  const both = updateMoves(originals, empty, [changedWest, changedEast]);
  assert.deepEqual([...both.values()], [
    { key: 'west', x: -1.25, y: 0.5, storey: -1, w: 1, h: 0.5 },
    changedEast,
  ]);
  assert.equal(empty.size, 0);
  assert.deepEqual([...updateMoves(originals, both, [west]).values()], [changedEast]);
  assert.equal(both.size, 2);
  assert.equal(updateMoves(originals, both, [west, east]).size, 0);
});

test('one multi-room edit is one undo step and an unchanged edit preserves redo', () => {
  const history = new MoveHistory();
  const original = history.current;
  const moved = updateMoves(originals, original, [west, east].map((room) => translateRoom(room, 1, 0, 0.5)));
  assert.equal(history.undo(), original);
  assert.equal(history.commit(moved), moved);
  assert.equal(history.undo(), original);
  assert.equal(history.commit(new Map()), original);
  assert.equal(history.redo(), moved);
  assert.equal(history.commit(new Map([...moved].reverse())), moved);
  assert.equal(history.undo(), original);
  const squeezed = updateMoves(originals, original, [squeezeRoom(west, -1)]);
  assert.equal(history.commit(squeezed), squeezed);
  assert.equal(history.redo(), squeezed);
  history.commit(new Map());
  assert.equal(history.undo(), squeezed);
  assert.equal(history.redo().size, 0);
});

test('opening a draft applies known changed placements and reports every missing room key', () => {
  const savedWest = { key: west.key, x: -1.25, y: 1.5, storey: -1, w: 0.75, h: 0.5 };
  const savedMoves = [
    { ...savedWest, key: 'missing:1' },
    savedWest,
    east,
    { ...savedWest, key: 'missing:2' },
  ];
  const restored = applyDraftMoves(originals, savedMoves);
  assert.deepEqual(restored.missing, ['missing:1', 'missing:2']);
  assert.deepEqual([...restored.moves.values()], [savedWest]);
  assert.deepEqual(applyDraftMoves(new Map(), savedMoves), {
    missing: savedMoves.map(({ key }) => key),
    moves: new Map(),
  });
  assert.equal(originals.get(west.key), west);

  const history = new MoveHistory(restored.moves);
  assert.equal(history.undo(), restored.moves);
  const revised = updateMoves(originals, history.current, [west]);
  assert.equal(sameMoves(history.commit(revised), restored.moves), false);
  assert.equal(sameMoves(history.undo(), restored.moves), true);
  assert.equal(sameMoves(new Map([[west.key, { ...savedWest }]]), restored.moves), true);
});
