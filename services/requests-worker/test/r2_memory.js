// A stand-in for the Workers R2 binding in memory, enough for the Worker's own calls: put, get (.body,
// .arrayBuffer()), delete (one key or a list). Lets the tests and the local server run with no account.
export class MemoryR2 {
  constructor() { this.objects = new Map(); }
  async put(key, value) {
    const bytes = value instanceof Uint8Array ? value : new Uint8Array(await new Response(value).arrayBuffer());
    this.objects.set(key, bytes.slice());
    return { key, size: bytes.length };
  }
  async get(key) {
    const bytes = this.objects.get(key);
    if (!bytes) return null;
    return { key, size: bytes.length, body: new Blob([bytes]).stream(), arrayBuffer: async () => bytes.slice().buffer };
  }
  async delete(keys) {
    for (const key of Array.isArray(keys) ? keys : [keys]) this.objects.delete(key);
  }
}
