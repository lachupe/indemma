const PREFIX = "/delta/";
const NAME = /^[A-Za-z0-9][A-Za-z0-9._-]*$/;
const MANIFEST = /^manifest(-[A-Za-z0-9._]+)?\.json(\.sig)?$/;

export function shortLived(name) {
  return MANIFEST.test(name);
}

function plain(status, text, extra = {}) {
  return new Response(text, { status, headers: { "content-type": "text/plain; charset=utf-8", ...extra } });
}

// The R2 range of a Range header: {offset, length?}, {suffix}, null for none or one this Worker does not serve
// (several ranges, other units: the whole object is sent), or "bad" for one that cannot be satisfied by any object.
export function parseRange(header) {
  if (!header) return null;
  const match = /^bytes=(\d*)-(\d*)$/.exec(header.trim());
  if (!match) return null;
  const [, first, last] = match;
  if (first === "" && last === "") return null;
  if (first === "") return Number(last) > 0 ? { suffix: Number(last) } : "bad";
  const offset = Number(first);
  if (last === "") return { offset };
  if (Number(last) < offset) return null;  // invalid: ignored, the whole object (RFC 9110)
  return { offset, length: Number(last) - offset + 1 };
}

function headersOf(object, name) {
  const headers = new Headers();
  if (object.writeHttpMetadata) object.writeHttpMetadata(headers);
  if (!headers.has("content-type")) {
    headers.set("content-type", name.endsWith(".json") ? "application/json" : "application/octet-stream");
  }
  headers.set("etag", object.httpEtag);
  headers.set("accept-ranges", "bytes");
  headers.set("cache-control", shortLived(name) ? "public, max-age=60" : "public, max-age=31536000, immutable");
  return headers;
}

function matches(value, etag, weak) {
  if (value.trim() === "*") return true;
  return (value.match(/(?:W\/)?"[^"]*"/g) || []).some((tag) => (weak ? tag.replace(/^W\//, "") : tag) === etag);
}

function condition(headers, object) {
  const match = headers.get("if-match");
  const none = headers.get("if-none-match");
  const modified = Math.floor(Number(object.uploaded) / 1000) * 1000;
  if (match !== null ? !matches(match, object.httpEtag, false) : modified > Date.parse(headers.get("if-unmodified-since"))) return 412;
  if (none !== null ? matches(none, object.httpEtag, true) : modified <= Date.parse(headers.get("if-modified-since"))) return 304;
  return 0;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const head = request.method === "HEAD";
    if (!head && request.method !== "GET") return plain(405, "method not allowed\n", { allow: "GET, HEAD" });
    if (!url.pathname.startsWith(PREFIX)) return plain(404, "not found\n");
    let name;
    try {
      name = decodeURIComponent(url.pathname.slice(PREFIX.length));
    } catch {
      return plain(404, "not found\n");
    }
    if (!NAME.test(name) || name.includes("..")) return plain(404, "not found\n");
    const key = PREFIX.slice(1) + name;
    const range = head ? null : parseRange(request.headers.get("range"));
    let object;
    try {
      if (head || range === "bad") {
        object = await env.BUCKET.head(key);
      } else {
        try {
          object = await env.BUCKET.get(key, { range: range || undefined });
        } catch (error) {
          if (!range) throw error;
          object = await env.BUCKET.head(key);
          if (!object || (object.size && !(range.offset >= object.size))) throw error;
        }
      }
    } catch {
      return new Response(null, { status: 503 });
    }
    if (!object) return plain(404, "not found\n");
    const headers = headersOf(object, name);
    const status = condition(request.headers, object);
    if (status) {
      await object.body?.cancel();
      if (status === 412) headers.delete("cache-control");
      return new Response(null, { status, headers });
    }
    if (head) {
      headers.set("content-length", String(object.size));
      return new Response(null, { status: 200, headers });
    }
    if (!object.body) return plain(416, "range not satisfiable\n", { "content-range": `bytes */${object.size}` });
    if (range && object.range) {
      const offset = object.range.offset ?? (object.size - object.range.suffix);
      const length = object.range.length ?? (object.size - offset);
      if (offset >= object.size || length <= 0) {
        return plain(416, "range not satisfiable\n", { "content-range": `bytes */${object.size}` });
      }
      headers.set("content-range", `bytes ${offset}-${offset + length - 1}/${object.size}`);
      headers.set("content-length", String(length));
      return new Response(object.body, { status: 206, headers });
    }
    headers.set("content-length", String(object.size));
    return new Response(object.body, { status: 200, headers });
  },
};
