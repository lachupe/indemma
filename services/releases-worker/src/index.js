// The releases Worker (FEAT.424/425, ADR 0193): serves the one cumulative delta from the private R2 bucket to the
// launcher. GET and HEAD /delta/<name> only, <name> flat (the delta's files are flat); the object's key in the bucket
// is the same path without the leading slash. No auth for reads (public content; integrity is the manifest's signature)
// and no write route at all.
//   200 the whole object; 206 with Content-Range for a single byte range (bytes=a-b, bytes=a-, bytes=-n); 416 for a
//   range past the end; 304 for a matching If-None-Match; 404 when absent (the launcher's "no delta"), also for any
//   path outside delta/; 405 for other methods.
// Cache: the manifests (manifest.json, read by launchers from before ADR 0537, and manifest-<platform>.json) and their
// signatures for 60 s (they switch on a publish), chunk files a year, immutable (their names carry the whole file's
// sha256).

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

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method !== "GET" && request.method !== "HEAD") {
      return plain(405, "method not allowed\n", { allow: "GET, HEAD" });
    }
    if (!url.pathname.startsWith(PREFIX)) return plain(404, "not found\n");
    const name = decodeURIComponent(url.pathname.slice(PREFIX.length));
    if (!NAME.test(name) || name.includes("..")) return plain(404, "not found\n");
    const key = PREFIX.slice(1) + name;
    if (request.method === "HEAD") {
      const object = await env.BUCKET.head(key);
      if (!object) return plain(404, "not found\n");
      const headers = headersOf(object, name);
      headers.set("content-length", String(object.size));
      return new Response(null, { status: 200, headers });
    }
    const range = parseRange(request.headers.get("range"));
    let object;
    try {
      object = range === "bad" ? undefined : await env.BUCKET.get(key, { range: range || undefined, onlyIf: request.headers });
    } catch (error) {
      object = undefined;  // R2 refuses a range past the end
    }
    if (object === undefined) {
      const head = await env.BUCKET.head(key);
      if (!head) return plain(404, "not found\n");
      return plain(416, "range not satisfiable\n", { "content-range": `bytes */${head.size}` });
    }
    if (!object) return plain(404, "not found\n");
    const headers = headersOf(object, name);
    if (!("body" in object) || object.body === undefined) {
      return new Response(null, { status: 304, headers });  // If-None-Match matched (onlyIf failed: no body)
    }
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
