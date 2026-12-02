// A stand-in for the R2 binding as this Worker calls it: head(key), get(key, {range, onlyIf}) with R2's answers (null
// when absent; an object without body when If-None-Match matches; a throw for a range that starts past the end).
export class RangeR2 {
  constructor() { this.objects = new Map(); }
  put(key, text) {
    const bytes = new TextEncoder().encode(text);
    this.objects.set(key, { bytes, etag: `e${this.objects.size}-${bytes.length}` });
  }
  meta(key, object) {
    return { key, size: object.bytes.length, httpEtag: `"${object.etag}"`, writeHttpMetadata() {} };
  }
  async head(key) {
    const object = this.objects.get(key);
    return object ? this.meta(key, object) : null;
  }
  async get(key, { range, onlyIf } = {}) {
    const object = this.objects.get(key);
    if (!object) return null;
    const meta = this.meta(key, object);
    const none = onlyIf && onlyIf.get && onlyIf.get("if-none-match");
    if (none && none.replaceAll(" ", "").split(",").includes(meta.httpEtag)) return meta;
    let bytes = object.bytes;
    if (range) {
      const size = bytes.length;
      const offset = range.suffix !== undefined ? Math.max(0, size - range.suffix) : range.offset;
      if (offset >= size) throw new Error("InvalidRange");
      const length = range.length !== undefined ? Math.min(range.length, size - offset) : size - offset;
      bytes = bytes.slice(offset, offset + length);
      meta.range = range.suffix !== undefined ? { suffix: Math.min(range.suffix, size) } : { offset, length };
    }
    return { ...meta, body: new Blob([bytes]).stream() };
  }
}
