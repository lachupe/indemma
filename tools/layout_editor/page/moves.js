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

export class MoveHistory {
  #past = [];
  #future = [];
  #current = new Map();

  get current() {
    return this.#current;
  }

  commit(moves) {
    const current = this.#current;
    if (moves.size === current.size && [...moves].every(([key, move]) =>
      current.has(key) && samePlacement(move, current.get(key)))) return current;
    this.#past.push(current);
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
