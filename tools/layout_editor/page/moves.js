const placementFields = ['x', 'y', 'storey', 'w', 'h'];

export function snap(value, step) {
  return Math.round(value / step) * step || 0;
}

export function translateRoom(room, dx, dy, step) {
  return { ...room, x: snap(room.x + dx, step), y: snap(room.y + dy, step) };
}

export function squeezeRoom(room, direction) {
  const quarter = 0.25;
  const resize = (size) => Math.min(1, Math.max(quarter, snap(size, quarter) + direction * quarter));
  return { ...room, w: resize(room.w), h: resize(room.h) };
}

function samePlacement(first, second) {
  return placementFields.every((field) => first[field] === second[field]);
}

export function sameMoves(first, second) {
  return first === second || (first.size === second.size &&
    [...first].every(([key, move]) => second.has(key) && samePlacement(move, second.get(key))));
}

export function updateMoves(originals, moves, rooms) {
  let next = moves;
  for (const { key, x, y, storey, w, h } of rooms) {
    const original = originals.get(key);
    const move = { key, x, y, storey, w, h };
    if (samePlacement(move, next.get(key) ?? original)) continue;
    if (next === moves) next = new Map(moves);
    if (samePlacement(move, original)) next.delete(key);
    else next.set(key, move);
  }
  return next;
}

export function applyDraftMoves(originals, savedMoves) {
  const present = [];
  const missing = [];
  for (const move of savedMoves) {
    if (originals.has(move.key)) present.push(move);
    else missing.push(move.key);
  }
  return { moves: updateMoves(originals, new Map(), present), missing };
}

export class MoveHistory {
  #past = [];
  #future = [];
  #current;

  constructor(initial = new Map()) {
    this.#current = initial;
  }

  get current() {
    return this.#current;
  }

  commit(moves) {
    if (sameMoves(moves, this.#current)) return this.#current;
    this.#past.push(this.#current);
    this.#current = moves;
    this.#future.length = 0;
    return moves;
  }

  undo() {
    if (this.#past.length) {
      this.#future.push(this.#current);
      this.#current = this.#past.pop();
    }
    return this.#current;
  }

  redo() {
    if (this.#future.length) {
      this.#past.push(this.#current);
      this.#current = this.#future.pop();
    }
    return this.#current;
  }
}
