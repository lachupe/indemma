// FEAT.125 stage 2: players' map requests (mrequest) and play updates (items, exits, mobs entries) gathered in one place.
//
//   POST /v1/register              {client_version}            -> {install_id, token}   (daily limits per address and overall)
//   POST /v1/records               {records: [...]}            -> {accepted, duplicate, rejected}
//   PUT  /v1/pictures/<id>         WebP bytes (<= MAX_PICTURE)   -> {ok, bytes}           (FEAT.363: the view of a request)
//        or gzip bytes for a performance report: its frame records
//        Authorization: Bearer <install_id>.<token>
//   GET  /v1/export?after=SEQ&limit=N                          -> {records, next_after}  (Claude's fetch)
//   POST /v1/admin/done            {ids: [...]}                -> {deleted, missing}     (filed or rejected: gone)
//   POST /v1/admin/block           {install_id, blocked}       -> {ok}
//   GET  /v1/admin/pictures/<id>                               -> the bytes              (tools/finds.py pull)
//        Authorization: Bearer <ADMIN_TOKEN>
//   GET  /v1/health                                            -> {ok}
//
// Every answer (errors and uncaught throws included) is JSON {"ok": bool, ...fields, "error"?: "..."} (FIX.822, ADR 0223).
//
// Storage is D1 (migrations/0001_init.sql). A record's id is the client's own (a request's request_id), so a retry
// of a batch is a no-op; the same kind and payload under a new id from the same install is a duplicate too.
// The Worker is the one queue (FEAT.279): a record stays until tools/finds.py has stored it (a find) or filed or rejected it
// (a request), then /v1/admin/done deletes it, so export serves only what nobody has processed; no machine keeps a cursor.
// FEAT.363: a request may carry one picture of the player's 3D view, kept in R2 (binding PICTURES) under pictures/<id>.webp,
// uploaded after its record by the same install and deleted with it by done. Only the picture route takes a body over
// MAX_BODY; the record's limits count the picture too (one per request record, nothing else may carry one).

export const KINDS = ["request", "update"];
const INSTALL_LIMITS = {  // per install: [per hour, per day], each the variable and its default; counted per kind (FIX.2345)
  request: [["MAX_REQUESTS_PER_HOUR", 200], ["MAX_REQUESTS_PER_DAY", 1000]],
  update: [["MAX_PER_HOUR", 60], ["MAX_PER_DAY", 300]],
};
export const UPDATE_STORES = ["items", "exits", "mobs", "rooms"];  // FEAT.417, FEAT.867: the data files a play update may change
export const MAX_KEY = 512;
export const MAX_BODY = 256 * 1024;      // bytes per upload
export const MAX_BATCH = 25;             // records per upload
export const MAX_PAYLOAD = 16 * 1024;    // bytes of one record's payload JSON
export const MAX_LINKS = 3;              // more web links than this in one record reads as spam
export const EXPORT_LIMIT = 500;
export const DONE_LIMIT = 100;           // ids per done call (D1 binds at most 100 values)
export const MAX_LOOKS = 3000;
export const MAX_LOOKS_PER_INSTALL = 40;
export const MAX_PICTURE = 1100 * 1024;  // bytes of one picture (the client's hard cap is 1 MB)

const HEX32 = /^[0-9a-f]{32}$/;
const HEX64 = /^[0-9a-f]{64}$/;
const CHARACTER = /^[A-Za-z]{0,20}$/;    // a MUME character name; "" when the client knows none
const SHORT = /^[\w.+:-]{0,128}$/;       // client version, world key
const AVATAR = /^[a-z0-9-]{5,40}$/;
const LINK = /https?:\/\//gi;

// FIX.822 (ADR 0223): every answer is one JSON shape, application/json: {"ok": bool, ...the route's fields, "error"?: "..."};
// `ok` is true for a 2xx. Only GET /v1/admin/pictures/<id> answers bytes (tools/finds.py; the game never asks for it).
const json = (body, status = 200) =>
  new Response(JSON.stringify({ ok: status >= 200 && status < 300, ...body }), { status, headers: { "content-type": "application/json" } });
const fail = (status, error) => json({ ok: false, error }, status);

const encoder = new TextEncoder();

function hex(buffer) {
  return [...new Uint8Array(buffer)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

export async function sha256(text) {
  return hex(await crypto.subtle.digest("SHA-256", encoder.encode(text)));
}

export async function installToken(secret, installId) {
  const key = await crypto.subtle.importKey("raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return hex(await crypto.subtle.sign("HMAC", key, encoder.encode(installId)));
}

function sameText(a, b) {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function bearer(request) {
  const header = request.headers.get("authorization") || "";
  return header.startsWith("Bearer ") ? header.slice(7).trim() : "";
}

async function readBytes(request, maximum) {
  if (!request.body) return new Uint8Array();
  const reader = request.body.getReader();
  try {
    let used = 0;
    const bytes = new Uint8Array(maximum);
    while (true) {
      const { done, value } = await reader.read();
      if (done) return bytes.subarray(0, used);
      if (value.byteLength > maximum - used) {
        await reader.cancel();
        return null;
      }
      bytes.set(value, used);
      used += value.byteLength;
    }
  } finally {
    reader.releaseLock();
  }
}

async function readBody(request) {
  const bytes = await readBytes(request, MAX_BODY);
  if (!bytes) return { error: "body too large" };
  const text = new TextDecoder().decode(bytes);
  try {
    const value = JSON.parse(text);
    return value && typeof value === "object" && !Array.isArray(value) ? { value } : { error: "body must be an object" };
  } catch {
    return { error: "body is not JSON" };
  }
}

const now = () => new Date().toISOString();
function limit(env, name, fallback) {
  const raw = String(env[name] ?? "").trim();
  return /^[0-9]+$/.test(raw) && Number.isSafeInteger(Number(raw)) ? Number(raw) : fallback;
}

// A record is checked alone; a bad one is rejected with its reason and the rest of the batch still counts.
export function checkRecord(record) {
  if (!record || typeof record !== "object") return "record must be an object";
  if (!HEX32.test(record.id ?? "")) return "id must be 32 lowercase hex characters";
  if (!KINDS.includes(record.kind)) return "unknown kind";
  if (typeof record.created_at !== "string" || record.created_at.length > 40 || Number.isNaN(Date.parse(record.created_at)))
    return "created_at must be an ISO time";
  if (!CHARACTER.test(record.character ?? "")) return "character must be a plain name";
  if (!SHORT.test(record.client_version ?? "")) return "bad client_version";
  if (!SHORT.test(record.world_key ?? "")) return "bad world_key";
  const map = record.map_sha256 ?? "";
  if (map !== "" && !HEX64.test(map)) return "map_sha256 must be 64 hex characters";
  const payload = record.payload;
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) return "payload must be an object";
  const text = JSON.stringify(payload);
  if (encoder.encode(text).length > MAX_PAYLOAD) return "payload too large";
  if ((text.match(LINK) || []).length > MAX_LINKS) return "too many links";
  if (record.kind === "request") {
    const description = payload.description;
    if (typeof description !== "string" || !description.trim() || description.length > 4096)
      return "a request needs a description of 1-4096 characters";
    if (payload.request_id !== record.id) return "a request's id must be its request_id";
  }
  if (record.kind === "update") {
    if (!UPDATE_STORES.includes(payload.store)) return "an update's store must be items, exits, mobs or rooms";
    if (typeof payload.key !== "string" || !payload.key || payload.key.length > MAX_KEY)
      return `an update's key must be a string of 1-${MAX_KEY} characters`;
    if (!payload.entry || typeof payload.entry !== "object" || Array.isArray(payload.entry)) return "an update's entry must be an object";
  }
  return "";
}

async function register(request, env) {
  const body = await readBody(request);
  if (body.error) return fail(400, body.error);
  const version = String(body.value.client_version ?? "");
  if (!SHORT.test(version)) return fail(400, "bad client_version");
  const day = now().slice(0, 10);
  const address = request.headers.get("cf-connecting-ip") || "local";
  const ipHash = await sha256(`${env.TOKEN_SECRET}|${day}|${address}`);
  const before = new Date(Date.now() - 2 * 86400e3).toISOString().slice(0, 10);
  await env.DB.prepare("DELETE FROM registrations WHERE day < ?").bind(before).run();
  const seen = await env.DB.prepare("SELECT count FROM registrations WHERE ip_hash = ? AND day = ?").bind(ipHash, day).first();
  if ((seen?.count ?? 0) >= limit(env, "MAX_REGISTER_PER_DAY", 20)) return fail(429, "too many new installs today");
  const today = await env.DB.prepare("SELECT COUNT(*) AS count FROM installs WHERE created_at >= ?").bind(day).first();
  if (today.count >= limit(env, "MAX_INSTALLS_PER_DAY", 200)) return fail(429, "too many new installs today");
  const installId = hex(crypto.getRandomValues(new Uint8Array(16)));
  await env.DB.batch([
    env.DB.prepare("INSERT INTO registrations (ip_hash, day, count) VALUES (?, ?, 1) " +
      "ON CONFLICT (ip_hash, day) DO UPDATE SET count = count + 1").bind(ipHash, day),
    env.DB.prepare("INSERT INTO installs (install_id, created_at, client_version) VALUES (?, ?, ?)").bind(installId, now(), version),
  ]);
  return json({ install_id: installId, token: await installToken(env.TOKEN_SECRET, installId) });
}

async function authInstall(request, env) {
  const [installId, token] = bearer(request).split(".");
  if (!HEX32.test(installId ?? "") || !token) return { error: fail(401, "missing install token") };
  if (!sameText(token, await installToken(env.TOKEN_SECRET, installId))) return { error: fail(401, "bad install token") };
  const row = await env.DB.prepare("SELECT blocked FROM installs WHERE install_id = ?").bind(installId).first();
  if (!row) return { error: fail(401, "unknown install") };
  if (row.blocked) return { error: fail(403, "install blocked") };
  return { installId };
}

async function upload(request, env) {
  const auth = await authInstall(request, env);
  if (auth.error) return auth.error;
  const body = await readBody(request);
  if (body.error) return fail(400, body.error);
  const records = body.value.records;
  if (!Array.isArray(records) || records.length === 0) return fail(400, "records must be a non-empty list");
  if (records.length > MAX_BATCH) return fail(413, `at most ${MAX_BATCH} records per upload`);

  const hour = new Date(Date.now() - 3600e3).toISOString();
  const day = new Date(Date.now() - 86400e3).toISOString();
  const { results: counted } = await env.DB.prepare("SELECT kind, SUM(received_at > ?) AS hour, COUNT(*) AS day FROM records " +
    "WHERE install_id = ? AND received_at > ? GROUP BY kind").bind(hour, auth.installId, day).all();
  const everyone = await env.DB.prepare("SELECT COUNT(*) AS count FROM records WHERE received_at > ?").bind(day).first();
  const room = Object.fromEntries(KINDS.map((kind) => {
    const used = counted.find((row) => row.kind === kind);
    const [perHour, perDay] = INSTALL_LIMITS[kind];
    return [kind, Math.min(limit(env, ...perHour) - (used?.hour ?? 0), limit(env, ...perDay) - (used?.day ?? 0))];
  }));
  let overall = limit(env, "MAX_RECORDS_PER_DAY", 5000) - everyone.count;

  const accepted = [], duplicate = [], rejected = [];
  // An update the project already took, from any install, is never stored again (FEAT.417: its id is its content's).
  // One query for the whole batch (D1 counts queries per invocation; FIX.822).
  const updateIds = records.filter((record) => !checkRecord(record) && record.kind === "update").map((record) => record.id);
  const taken = new Set();
  if (updateIds.length) {
    const { results } = await env.DB.prepare(`SELECT id FROM taken_updates WHERE id IN (${updateIds.map(() => "?").join(", ")})`)
      .bind(...updateIds).all();
    for (const row of results) taken.add(row.id);
  }
  for (const record of records) {
    const reason = checkRecord(record);
    if (reason) { rejected.push({ id: String(record?.id ?? ""), reason }); continue; }
    if (overall <= 0 || room[record.kind] <= 0) { rejected.push({ id: record.id, reason: "rate limit", retry: true }); continue; }
    if (record.kind === "update" && taken.has(record.id)) {
      duplicate.push(record.id);
      continue;
    }
    const payload = JSON.stringify(record.payload);
    const hash = await sha256(`${record.kind}\n${payload}`);
    const result = await env.DB.prepare("INSERT OR IGNORE INTO records (id, install_id, kind, content_hash, created_at, " +
      "received_at, character, client_version, map_sha256, world_key, payload) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")
      .bind(record.id, auth.installId, record.kind, hash, record.created_at, now(), record.character ?? "",
        record.client_version ?? "", record.map_sha256 ?? "", record.world_key ?? "", payload).run();
    if (result.meta.changes) { accepted.push(record.id); room[record.kind] -= 1; overall -= 1; } else duplicate.push(record.id);
  }
  return json({ accepted, duplicate, rejected }, rejected.some((r) => r.retry) ? 429 : 200);
}

async function listLooks(request, env) {
  const auth = await authInstall(request, env);
  if (auth.error) return auth.error;
  const { results } = await env.DB.prepare("SELECT name, avatar FROM looks JOIN installs USING (install_id) " +
    "WHERE installs.blocked = 0 ORDER BY looks.rowid DESC LIMIT ?").bind(MAX_LOOKS).all();
  return json({ looks: Object.fromEntries(results.map((row) => [row.name, row.avatar]).sort(([a], [b]) => (a < b ? -1 : 1))) });
}

async function putLook(request, env) {
  const auth = await authInstall(request, env);
  if (auth.error) return auth.error;
  const body = await readBody(request);
  if (body.error) return fail(400, body.error);
  const { name, avatar } = body.value;
  if (typeof name !== "string" || !HEX32.test(name)) return fail(400, "name must be 32 lowercase hex characters");
  if (typeof avatar !== "string" || !AVATAR.test(avatar)) return fail(400, "avatar must be an avatar's id");
  const today = now().slice(0, 10);
  const counter = await env.DB.prepare("INSERT INTO registrations (ip_hash, day, count) VALUES (?, ?, 1) " +
    "ON CONFLICT (ip_hash, day) DO UPDATE SET count = count + 1 WHERE count < ?")
    .bind(`look:${auth.installId}`, today, limit(env, "MAX_LOOK_CHANGES_PER_DAY", 60)).run();
  if (!counter.meta.changes) return fail(429, "too many looks today");
  const held = await env.DB.prepare("SELECT COUNT(*) AS count FROM looks WHERE install_id = ? AND name <> ?").bind(auth.installId, name).first();
  if (held.count >= MAX_LOOKS_PER_INSTALL) return fail(413, `at most ${MAX_LOOKS_PER_INSTALL} characters per install`);
  await env.DB.prepare("INSERT OR REPLACE INTO looks (name, avatar, install_id) VALUES (?, ?, ?)").bind(name, avatar, auth.installId).run();
  return json({});
}

async function dropLooks(request, env) {
  const auth = await authInstall(request, env);
  if (auth.error) return auth.error;
  const result = await env.DB.prepare("DELETE FROM looks WHERE install_id = ?").bind(auth.installId).run();
  return json({ deleted: result.meta.changes });
}

async function sweepPictures(env) {
  if (!env.PICTURES) return;
  await env.DB.prepare("UPDATE picture_cleanup SET due = 0 WHERE due > 0 AND due <= unixepoch()").run();
  const { results } = await env.DB.prepare("SELECT key FROM picture_cleanup WHERE due = 0 LIMIT 100").all();
  if (!results.length) return;
  const keys = results.map((item) => item.key);
  await env.PICTURES.delete(keys);
  const marks = keys.map(() => "?").join(",");
  await env.DB.prepare(`DELETE FROM picture_cleanup WHERE key IN (${marks})`).bind(...keys).run();
}

function isWebp(bytes) {
  const tag = (at) => String.fromCharCode(...bytes.subarray(at, at + 4));
  return bytes.length >= 12 && tag(0) === "RIFF" && tag(8) === "WEBP";
}

const isGzip = (bytes) => bytes.length >= 18 && bytes[0] === 0x1f && bytes[1] === 0x8b && bytes[2] === 8;

async function putPicture(request, env, id) {
  const auth = await authInstall(request, env);
  if (auth.error) return auth.error;
  if (!env.PICTURES) return fail(503, "pictures are not taken here");
  if (!HEX32.test(id)) return fail(400, "id must be 32 lowercase hex characters");
  const declared = Number.parseInt(request.headers.get("content-length") ?? "", 10);
  if (declared > MAX_PICTURE) return fail(413, "picture too large");
  const bytes = await readBytes(request, MAX_PICTURE);
  if (!bytes) return fail(413, "picture too large");
  const row = await env.DB.prepare("SELECT seq, install_id, kind, picture, json_extract(payload, '$.kind') AS about FROM records WHERE id = ?").bind(id).first();
  if (!row || row.install_id !== auth.installId || row.kind !== "request") return fail(404, "no request of this install has that id");
  const report = row.about === "run_report";
  if (!(report ? isGzip : isWebp)(bytes)) return fail(415, report ? "frame records must be gzip" : "a picture must be WebP");
  if (row.picture) return json({ ok: true, bytes: row.picture, duplicate: true });
  await sweepPictures(env);
  const key = `pictures/${id}/${crypto.randomUUID()}.${report ? "gz" : "webp"}`;
  const maxBytes = limit(env, "MAX_PICTURE_BYTES", 8589934592);
  const maxCount = limit(env, "MAX_PICTURES_PER_DAY", 1000);
  const capacity = "COALESCE((SELECT SUM(picture) FROM records), 0) + ? <= ? AND " +
    "COALESCE((SELECT count FROM registrations WHERE ip_hash = 'pictures' AND day = date('now')), 0) < ?";
  const staged = await env.DB.prepare("INSERT INTO picture_cleanup (key, due) SELECT ?, unixepoch() + 86400 WHERE " + capacity)
    .bind(key, bytes.length, maxBytes, maxCount).run();
  if (!staged.meta.changes) return fail(507, "picture limit reached");
  let attached;
  try {
    await env.PICTURES.put(key, bytes, { httpMetadata: { contentType: report ? "application/gzip" : "image/webp" } });
    attached = await env.DB.prepare("UPDATE records SET picture = ?, picture_key = ? WHERE seq = ? AND picture = 0 " +
      "AND EXISTS (SELECT 1 FROM picture_cleanup WHERE key = ? AND due > unixepoch()) AND " + capacity)
      .bind(bytes.length, key, row.seq, key, bytes.length, maxBytes, maxCount).run();
  } finally {
    if (!attached?.meta.changes) {
      await env.DB.prepare("UPDATE picture_cleanup SET due = 0 WHERE key = ?").bind(key).run();
      await sweepPictures(env);
    }
  }
  if (!attached.meta.changes) {
    const current = await env.DB.prepare("SELECT picture FROM records WHERE seq = ?").bind(row.seq).first();
    if (!current) return fail(404, "request removed");
    if (current.picture) return json({ bytes: current.picture, duplicate: true });
    return fail(507, "picture limit reached");
  }
  return json({ ok: true, bytes: bytes.length });
}

async function getPicture(env, id) {
  if (!HEX32.test(id) || !env.PICTURES) return fail(404, "no picture");
  const row = await env.DB.prepare("SELECT picture_key FROM records WHERE id = ?").bind(id).first();
  if (!row?.picture_key) return fail(404, "no picture");
  const object = await env.PICTURES.get(row.picture_key);
  if (!object) return fail(404, "no picture");
  return new Response(object.body, { headers: { "content-type": row.picture_key.endsWith(".gz") ? "application/gzip" : "image/webp" } });
}

async function isAdmin(request, env) {
  if (!env.ADMIN_TOKEN) return false;
  const [presented, expected] = await Promise.all([bearer(request), env.ADMIN_TOKEN].map(
    (token) => crypto.subtle.digest("SHA-256", encoder.encode(token))));
  if (crypto.subtle.timingSafeEqual) return crypto.subtle.timingSafeEqual(presented, expected);
  return sameText(hex(presented), hex(expected));
}

async function exportRecords(url, env) {
  const after = Number.parseInt(url.searchParams.get("after") ?? "0", 10) || 0;
  const requested = url.searchParams.get("limit") ?? String(EXPORT_LIMIT);
  if (!/^[0-9]+$/.test(requested) || Number(requested) < 1) return fail(400, "limit must be a positive integer");
  const count = Math.min(Number(requested), EXPORT_LIMIT);
  const { results } = await env.DB.prepare("SELECT seq, id, install_id, kind, created_at, received_at, character, " +
    "client_version, map_sha256, world_key, picture, payload FROM records WHERE seq > ? ORDER BY seq LIMIT ?").bind(after, count).all();
  const records = results.map((row) => ({ ...row, payload: JSON.parse(row.payload) }));
  return json({ records, next_after: records.length ? records[records.length - 1].seq : after });
}

async function done(request, env) {
  const body = await readBody(request);
  if (body.error) return fail(400, body.error);
  const ids = body.value.ids;
  if (!Array.isArray(ids) || ids.length === 0 || ids.length > DONE_LIMIT || !ids.every((id) => HEX32.test(String(id))))
    return fail(400, `ids must be 1-${DONE_LIMIT} record ids`);
  const unique = [...new Set(ids)];
  const marks = unique.map(() => "?").join(", ");
  const { results } = await env.DB.prepare(`DELETE FROM records WHERE id IN (${marks}) RETURNING id`).bind(...unique).all();
  const found = results.map((row) => row.id);
  await sweepPictures(env);
  return json({ deleted: found, missing: unique.filter((id) => !found.includes(id)) });
}

async function block(request, env) {
  const body = await readBody(request);
  if (body.error) return fail(400, body.error);
  const installId = String(body.value.install_id ?? "");
  if (!HEX32.test(installId)) return fail(400, "bad install_id");
  const blocked = body.value.blocked === false ? 0 : 1;
  const result = await env.DB.prepare("UPDATE installs SET blocked = ? WHERE install_id = ?").bind(blocked, installId).run();
  return result.meta.changes ? json({ ok: true }) : fail(404, "unknown install");
}

// FIX.822: any throw (a D1 error such as a missing table, R2, a bug) is answered with the one JSON shape, never with
// Cloudflare's own HTML error page (1101), which the game could not read. The cause goes to the log (wrangler tail).
export default {
  async fetch(request, env) {
    try {
      return await answer(request, env);
    } catch (error) {
      console.error("uncaught", request.method, new URL(request.url).pathname, error?.stack ?? String(error));
      return fail(500, "the server had an error");
    }
  },
};

// The router: one answer for each route (see the table at the top).
async function answer(request, env) {
  if (!env.TOKEN_SECRET) return fail(500, "TOKEN_SECRET is not set");
  const url = new URL(request.url);
  const route = `${request.method} ${url.pathname}`;
  if (route === "GET /v1/health") return json({ ok: true });
  if (route === "POST /v1/register") return register(request, env);
  if (route === "POST /v1/records") return upload(request, env);
  if (route === "GET /v1/looks") return listLooks(request, env);
  if (route === "PUT /v1/looks") return putLook(request, env);
  if (route === "DELETE /v1/looks") return dropLooks(request, env);
  const picture = url.pathname.match(/^\/v1\/pictures\/([^/]+)$/);
  if (picture && request.method === "PUT") return putPicture(request, env, picture[1]);
  const adminPicture = url.pathname.match(/^\/v1\/admin\/pictures\/([^/]+)$/);
  if (adminPicture && request.method === "GET")
    return await isAdmin(request, env) ? getPicture(env, adminPicture[1]) : fail(401, "admin token required");
  const admin = { "GET /v1/export": () => exportRecords(url, env), "POST /v1/admin/block": () => block(request, env),
    "POST /v1/admin/done": () => done(request, env) }[route];
  if (admin) return await isAdmin(request, env) ? admin() : fail(401, "admin token required");
  return fail(404, "not found");
}
