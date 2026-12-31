// The Worker's rules over a local D1 (test/d1_sqlite.js): tokens, idempotent uploads, limits, export, done, blocking.
//   node --test test/*.test.js
import { test } from "node:test";
import assert from "node:assert/strict";
import worker, { MAX_BATCH, MAX_LOOKS, MAX_PICTURE } from "../src/index.js";
import { LocalD1 } from "./d1_sqlite.js";
import { MemoryR2 } from "./r2_memory.js";

const BASE = "http://worker.test";

function freshEnv(extra = {}) {
  return { DB: new LocalD1(), PICTURES: new MemoryR2(), TOKEN_SECRET: "secret", ADMIN_TOKEN: "admin", MAX_PER_HOUR: "60", MAX_PER_DAY: "300",
    MAX_REGISTER_PER_DAY: "5", MAX_INSTALLS_PER_DAY: "200", MAX_RECORDS_PER_DAY: "5000", ...extra };
}

async function call(env, method, path, { body, token, ip = "10.0.0.1" } = {}) {
  const headers = { "content-type": "application/json", "cf-connecting-ip": ip };
  if (token) headers.authorization = `Bearer ${token}`;
  const response = await worker.fetch(new Request(BASE + path,
    { method, headers, body: body === undefined ? undefined : typeof body === "string" ? body : JSON.stringify(body) }), env);
  return { status: response.status, body: await response.json() };
}

async function register(env, ip) {
  const { status, body } = await call(env, "POST", "/v1/register", { body: { client_version: "0.9.0" }, ip });
  assert.equal(status, 200);
  return `${body.install_id}.${body.token}`;
}

let counter = 0;
function request(text = "Move this room closer to the gate") {
  const id = (++counter).toString(16).padStart(32, "0");
  return { id, kind: "request", created_at: "2026-11-06T10:00:00Z", character: "Idwar", client_version: "0.9.0",
    map_sha256: "a".repeat(64), world_key: "w-123", payload: { schema_version: 1, request_id: id, description: text } };
}

function update(text) {  // a play update (FEAT.417) carrying `text`
  return { id: (++counter).toString(16).padStart(32, "0"), kind: "update", created_at: "2026-11-06T10:00:00Z",
    payload: { store: "mobs", key: "an orc", entry: { sources: { examined: { reply: text } } } } };
}

test("an install registers and uploads; a retry of the same batch is a no-op", async () => {
  const env = freshEnv();
  const token = await register(env);
  const records = [request(), update("A big orc.")];
  const first = await call(env, "POST", "/v1/records", { body: { records }, token });
  assert.equal(first.status, 200);
  assert.deepEqual(first.body.accepted, records.map((r) => r.id));
  const again = await call(env, "POST", "/v1/records", { body: { records }, token });
  assert.deepEqual(again.body.accepted, []);
  assert.deepEqual(again.body.duplicate, records.map((r) => r.id));
});

test("the same text under a new id from one install is a duplicate", async () => {
  const env = freshEnv();
  const token = await register(env);
  await call(env, "POST", "/v1/records", { body: { records: [update("Same words.")] }, token });
  const second = await call(env, "POST", "/v1/records", { body: { records: [update("Same words.")] }, token });
  assert.equal(second.body.duplicate.length, 1);
});

test("uploads need a valid install token", async () => {
  const env = freshEnv();
  const token = await register(env);
  const [id] = token.split(".");
  assert.equal((await call(env, "POST", "/v1/records", { body: { records: [request()] } })).status, 401);
  assert.equal((await call(env, "POST", "/v1/records", { body: { records: [request()] }, token: `${id}.${"0".repeat(64)}` })).status, 401);
  const stranger = "f".repeat(32);
  const forged = (await import("../src/index.js")).installToken("secret", stranger);
  assert.equal((await call(env, "POST", "/v1/records", { body: { records: [request()] }, token: `${stranger}.${await forged}` })).status, 401);
});

test("bad records are rejected one by one, the rest still count", async () => {
  const env = freshEnv();
  const token = await register(env);
  const spam = update("buy gold " + "http://x.example ".repeat(4));
  const noText = request("   ");
  const wrongKind = { ...update("x"), kind: "tell" };
  const badName = { ...update("y"), character: "Idwar the Great" };
  const good = request();
  const result = await call(env, "POST", "/v1/records", { body: { records: [spam, noText, wrongKind, badName, good] }, token });
  assert.deepEqual(result.body.accepted, [good.id]);
  assert.deepEqual(result.body.rejected.map((r) => r.reason),
    ["too many links", "a request needs a description of 1-4096 characters", "unknown kind", "character must be a plain name"]);
});

test("an update needs a known store, a key of 1-512 characters and an object entry", async () => {
  const env = freshEnv();
  const token = await register(env);
  const bad = (payload) => ({ ...update("x"), payload });
  const good = { ...update("fine"), payload: { store: "rooms", key: "mume:1", entry: { name: "A Burnt Yard" } } };
  const records = [bad({ store: "places", key: "k", entry: {} }), bad({ store: "items", key: "", entry: {} }),
    bad({ store: "items", key: "k".repeat(513), entry: {} }), bad({ store: "exits", key: "mume:1", entry: [] }),
    bad({ store: "exits", key: "mume:1" }), { ...update("x"), kind: "examine" }, good];
  const result = await call(env, "POST", "/v1/records", { body: { records }, token });
  assert.deepEqual(result.body.accepted, [good.id]);
  assert.deepEqual(result.body.rejected.map((r) => r.reason), [
    "an update's store must be items, exits, mobs or rooms", "an update's key must be a string of 1-512 characters",
    "an update's key must be a string of 1-512 characters", "an update's entry must be an object",
    "an update's entry must be an object", "unknown kind"]);
});

test("size caps: batch length, body bytes, payload bytes", async () => {
  const env = freshEnv();
  const token = await register(env);
  const many = Array.from({ length: MAX_BATCH + 1 }, () => update(String(Math.random())));
  assert.equal((await call(env, "POST", "/v1/records", { body: { records: many }, token })).status, 413);
  const huge = JSON.stringify({ records: [update("z".repeat(300 * 1024))] });
  assert.equal((await call(env, "POST", "/v1/records", { body: huge, token })).status, 400);
  const big = await call(env, "POST", "/v1/records", { body: { records: [update("z".repeat(20 * 1024))] }, token });
  assert.equal(big.body.rejected[0].reason, "payload too large");
});

test("rate limit: records past the hour's allowance are refused with retry", async () => {
  const env = freshEnv({ MAX_PER_HOUR: "3" });
  const token = await register(env);
  const records = Array.from({ length: 5 }, (_, i) => update(`words ${i}`));
  const result = await call(env, "POST", "/v1/records", { body: { records }, token });
  assert.equal(result.status, 429);
  assert.equal(result.body.accepted.length, 3);
  assert.ok(result.body.rejected.every((r) => r.reason === "rate limit" && r.retry));
});

const updates = (n) => Array.from({ length: n }, (_, i) => update(`finds ${counter} ${i}`));
const requests = (n) => Array.from({ length: n }, (_, i) => request(`report ${counter} ${i}`));

test("finds at their limit never refuse a report in the same upload, and the other way round", async () => {
  const env = freshEnv({ MAX_PER_HOUR: "2", MAX_REQUESTS_PER_HOUR: "3" });
  const token = await register(env);
  const first = await call(env, "POST", "/v1/records", { body: { records: [...updates(3), ...requests(2)] }, token });
  assert.equal(first.status, 429);
  assert.equal(first.body.accepted.length, 4);
  assert.equal(first.body.rejected.length, 1);
  const sent = requests(2);
  const found = updates(1);
  const second = await call(env, "POST", "/v1/records", { body: { records: [...sent, ...found] }, token });
  assert.equal(second.status, 429);
  assert.deepEqual(second.body.accepted, [sent[0].id]);
  assert.deepEqual(second.body.rejected, [{ id: sent[1].id, reason: "rate limit", retry: true },
    { id: found[0].id, reason: "rate limit", retry: true }]);

  const other = await register(env, "10.0.0.2");
  await call(env, "POST", "/v1/records", { body: { records: requests(3) }, token: other });
  const third = await call(env, "POST", "/v1/records", { body: { records: [...requests(1), ...updates(2)] }, token: other });
  assert.equal(third.body.accepted.length, 2);
  assert.equal(third.body.rejected.length, 1);
});

test("each kind has its own day's allowance; reports default to 200 an hour and 1000 a day", async () => {
  const env = freshEnv({ MAX_PER_DAY: "1", MAX_REQUESTS_PER_DAY: "2" });
  const token = await register(env);
  const result = await call(env, "POST", "/v1/records", { body: { records: [...updates(2), ...requests(3)] }, token });
  assert.equal(result.body.accepted.length, 3);

  const usual = freshEnv();
  delete usual.MAX_PER_HOUR;
  delete usual.MAX_PER_DAY;
  const install = await register(usual);
  const age = async (hours) => usual.DB.prepare("UPDATE records SET received_at = ?")
    .bind(new Date(Date.now() - hours * 3600e3).toISOString()).run();
  const send = async (records) => (await call(usual, "POST", "/v1/records", { body: { records }, token: install })).body.accepted.length;
  let hour = 0;
  for (let i = 0; i < 9; i++) hour += await send(requests(MAX_BATCH));
  assert.equal(hour, 200);
  let day = hour;
  for (let round = 0; round < 6; round++) {
    await age(2);
    for (let i = 0; i < 9; i++) day += await send(requests(MAX_BATCH));
  }
  assert.equal(day, 1000);
  let finds = 0;
  for (let i = 0; i < 3; i++) finds += await send(updates(MAX_BATCH));
  assert.equal(finds, 60);
});

test("registration is limited per address and day", async () => {
  const env = freshEnv({ MAX_REGISTER_PER_DAY: "2" });
  await register(env, "1.2.3.4");
  await register(env, "1.2.3.4");
  assert.equal((await call(env, "POST", "/v1/register", { body: {}, ip: "1.2.3.4" })).status, 429);
  await register(env, "5.6.7.8");
  const stored = await env.DB.prepare("SELECT ip_hash FROM registrations").all();
  assert.ok(stored.results.every((row) => !row.ip_hash.includes("1.2.3.4")));
});

test("new installs are capped per day over all addresses", async () => {
  const env = freshEnv({ MAX_INSTALLS_PER_DAY: "2" });
  await register(env, "1.1.1.1");
  await register(env, "2.2.2.2");
  assert.equal((await call(env, "POST", "/v1/register", { body: {}, ip: "3.3.3.3" })).status, 429);
});

test("records are capped per day over all installs", async () => {
  const env = freshEnv({ MAX_RECORDS_PER_DAY: "3" });
  const first = await register(env, "1.1.1.1");
  const second = await register(env, "2.2.2.2");
  await call(env, "POST", "/v1/records", { body: { records: [update("a"), update("b")] }, token: first });
  const result = await call(env, "POST", "/v1/records", { body: { records: [update("c"), update("d")] }, token: second });
  assert.equal(result.status, 429);
  assert.equal(result.body.accepted.length, 1);
  assert.equal(result.body.rejected[0].reason, "rate limit");
});

test("export pages by cursor and needs the admin token", async () => {
  const env = freshEnv();
  const token = await register(env);
  const records = [request(), update("one"), update("two")];
  await call(env, "POST", "/v1/records", { body: { records }, token });
  assert.equal((await call(env, "GET", "/v1/export")).status, 401);
  assert.equal((await call(env, "GET", "/v1/export", { token: "wrong" })).status, 401);
  const page = await call(env, "GET", "/v1/export?after=0&limit=2", { token: "admin" });
  assert.deepEqual(page.body.records.map((r) => r.id), records.slice(0, 2).map((r) => r.id));
  assert.equal(page.body.records[0].payload.description, records[0].payload.description);
  assert.equal(page.body.records[0].character, "Idwar");
  const rest = await call(env, "GET", `/v1/export?after=${page.body.next_after}`, { token: "admin" });
  assert.deepEqual(rest.body.records.map((r) => r.id), [records[2].id]);
  const done = await call(env, "GET", `/v1/export?after=${rest.body.next_after}`, { token: "admin" });
  assert.deepEqual(done.body, { ok: true, records: [], next_after: rest.body.next_after });
});

test("done deletes filed records: export never serves them again, a retry is a no-op, the admin token is needed", async () => {
  const env = freshEnv();
  const token = await register(env);
  const records = [request("first"), request("second"), update("An orc.")];
  await call(env, "POST", "/v1/records", { body: { records }, token });
  const body = { ids: [records[0].id, records[2].id] };
  assert.equal((await call(env, "POST", "/v1/admin/done", { body, token })).status, 401);
  const gone = await call(env, "POST", "/v1/admin/done", { body, token: "admin" });
  assert.equal(gone.status, 200);
  assert.deepEqual(gone.body.deleted.sort(), body.ids.sort());
  const left = await call(env, "GET", "/v1/export?after=0", { token: "admin" });
  assert.deepEqual(left.body.records.map((r) => r.id), [records[1].id]);
  const again = await call(env, "POST", "/v1/admin/done", { body, token: "admin" });
  assert.deepEqual([again.body.deleted, again.body.missing.sort()], [[], body.ids.sort()]);
  assert.equal((await call(env, "POST", "/v1/admin/done", { body: { ids: ["nope"] }, token: "admin" })).status, 400);
  assert.equal((await call(env, "POST", "/v1/admin/done", { body: { ids: [] }, token: "admin" })).status, 400);
});

test("an update already taken, from any install, is never stored again (FEAT.417)", async () => {
  const env = freshEnv();
  const first = await register(env, "10.0.0.1");
  const second = await register(env, "10.0.0.2");
  const known = update("A grey wolf.");
  await call(env, "POST", "/v1/records", { body: { records: [known] }, token: first });
  await call(env, "POST", "/v1/admin/done", { body: { ids: [known.id] }, token: "admin" });
  const again = await call(env, "POST", "/v1/records", { body: { records: [known] }, token: second });
  assert.deepEqual([again.body.accepted, again.body.duplicate], [[], [known.id]]);
  const left = await call(env, "GET", "/v1/export?after=0", { token: "admin" });
  assert.deepEqual(left.body.records, []);
  // A request is not remembered that way: only updates are.
  const asked = request("a request");
  await call(env, "POST", "/v1/records", { body: { records: [asked] }, token: first });
  await call(env, "POST", "/v1/admin/done", { body: { ids: [asked.id] }, token: "admin" });
  const resent = await call(env, "POST", "/v1/records", { body: { records: [asked] }, token: first });
  assert.deepEqual(resent.body.accepted, [asked.id]);
});

test("a blocked install can no longer upload", async () => {
  const env = freshEnv();
  const token = await register(env);
  const [id] = token.split(".");
  assert.equal((await call(env, "POST", "/v1/admin/block", { body: { install_id: id }, token: "admin" })).status, 200);
  assert.equal((await call(env, "POST", "/v1/records", { body: { records: [request()] }, token })).status, 403);
});

// FEAT.363: one picture of the player's view per request, from the install that sent the request, deleted with it.
function webp(size) {
  const bytes = new Uint8Array(size);
  bytes.set(new TextEncoder().encode("RIFF"), 0);
  bytes.set(new TextEncoder().encode("WEBP"), 8);
  return bytes;
}

async function putPicture(env, id, bytes, token) {
  const headers = { "content-type": bytes[0] === 0x1f ? "application/gzip" : "image/webp", "cf-connecting-ip": "10.0.0.1" };
  if (token) headers.authorization = `Bearer ${token}`;
  const response = await worker.fetch(new Request(`${BASE}/v1/pictures/${id}`, { method: "PUT", headers, body: bytes }), env);
  return { status: response.status, body: await response.json() };
}

test("a request's picture: uploaded by its install, exported as its size, fetched by admin, deleted with the record", async () => {
  const env = freshEnv();
  const token = await register(env);
  const records = [request("look at this wall"), request("and this one")];
  await call(env, "POST", "/v1/records", { body: { records }, token });
  const picture = webp(200 * 1024);
  const put = await putPicture(env, records[0].id, picture, token);
  assert.equal(put.status, 200);
  assert.equal(put.body.bytes, picture.length);
  assert.equal((await putPicture(env, records[0].id, picture, token)).body.duplicate, true);
  const page = await call(env, "GET", "/v1/export?after=0", { token: "admin" });
  assert.deepEqual(page.body.records.map((r) => r.picture), [picture.length, 0]);
  const path = `/v1/admin/pictures/${records[0].id}`;
  assert.equal((await worker.fetch(new Request(BASE + path), env)).status, 401);
  const got = await worker.fetch(new Request(BASE + path, { headers: { authorization: "Bearer admin" } }), env);
  assert.equal(got.status, 200);
  assert.equal((await got.arrayBuffer()).byteLength, picture.length);
  await call(env, "POST", "/v1/admin/done", { body: { ids: [records[0].id] }, token: "admin" });
  assert.equal(env.PICTURES.objects.size, 0);
  const gone = await worker.fetch(new Request(BASE + path, { headers: { authorization: "Bearer admin" } }), env);
  assert.equal(gone.status, 404);
});

function runReport() {
  const record = request("Performance report");
  Object.assign(record.payload, { kind: "run_report", summary: {}, slowest: [], telemetry: { format: "gzip", bytes: 64 } });
  return record;
}

function gzip(size) {
  const bytes = new Uint8Array(size);
  bytes.set([0x1f, 0x8b, 8]);
  return bytes;
}

test("a performance report carries gzip frame records, a map request only a WebP picture", async () => {
  const env = freshEnv();
  const token = await register(env);
  const [report, asked] = [runReport(), request("look at this wall")];
  await call(env, "POST", "/v1/records", { body: { records: [report, asked] }, token });
  assert.equal((await putPicture(env, report.id, webp(64), token)).status, 415);
  assert.equal((await putPicture(env, asked.id, gzip(64), token)).status, 415);
  assert.equal(env.PICTURES.objects.size, 0);
  assert.equal((await putPicture(env, report.id, gzip(MAX_PICTURE + 1), token)).status, 413);
  const put = await putPicture(env, report.id, gzip(300), token);
  assert.deepEqual([put.status, put.body.bytes], [200, 300]);
  assert.equal((await putPicture(env, report.id, gzip(300), token)).body.duplicate, true);
  const admin = { headers: { authorization: "Bearer admin" } };
  const got = await worker.fetch(new Request(`${BASE}/v1/admin/pictures/${report.id}`, admin), env);
  assert.equal(got.headers.get("content-type"), "application/gzip");
  assert.equal((await got.arrayBuffer()).byteLength, 300);
  await call(env, "POST", "/v1/admin/done", { body: { ids: [report.id] }, token: "admin" });
  assert.equal(env.PICTURES.objects.size, 0);
});

test("pictures: size cap on that route only, WebP only, only for the install's own request", async () => {
  const env = freshEnv();
  const token = await register(env, "1.1.1.1");
  const other = await register(env, "2.2.2.2");
  const mine = request("my request");
  const find = update("an orc");
  await call(env, "POST", "/v1/records", { body: { records: [mine, find] }, token });
  assert.equal((await putPicture(env, mine.id, webp(64))).status, 401);
  assert.equal((await putPicture(env, mine.id, webp(MAX_PICTURE + 1), token)).status, 413);
  assert.equal((await putPicture(env, mine.id, new Uint8Array(64), token)).status, 415);
  assert.equal((await putPicture(env, mine.id, webp(64), other)).status, 404);
  assert.equal((await putPicture(env, find.id, webp(64), token)).status, 404);
  assert.equal((await putPicture(env, "f".repeat(32), webp(64), token)).status, 404);
  assert.equal((await putPicture(env, mine.id, webp(MAX_PICTURE), token)).status, 200);
  // The records route keeps its own cap: a picture-sized JSON body is still refused there.
  const huge = JSON.stringify({ records: [update("z".repeat(600 * 1024))] });
  assert.equal((await call(env, "POST", "/v1/records", { body: huge, token })).status, 400);
  assert.equal(env.PICTURES.objects.size, 1);
});

test("pictures: total-size cap and daily cap refuse the picture with 507, never the record", async () => {
  const env = freshEnv({ MAX_PICTURE_BYTES: String(300 * 1024), MAX_PICTURES_PER_DAY: "3" });
  const token = await register(env);
  const records = [request("a"), request("b"), request("c")];
  assert.equal((await call(env, "POST", "/v1/records", { body: { records }, token })).status, 200);
  assert.equal((await putPicture(env, records[0].id, webp(200 * 1024), token)).status, 200);
  assert.equal((await putPicture(env, records[1].id, webp(200 * 1024), token)).status, 507);
  assert.equal((await putPicture(env, records[1].id, webp(100 * 1024), token)).status, 200);
  // Space freed by done is usable again; records stay accepted at the cap.
  assert.equal((await call(env, "POST", "/v1/records", { body: { records: [request("d")] }, token })).status, 200);
  assert.equal(env.PICTURES.objects.size, 2);

  const day = freshEnv({ MAX_PICTURES_PER_DAY: "2" });
  const t = await register(day);
  const rs = [request("1"), request("2"), request("3")];
  await call(day, "POST", "/v1/records", { body: { records: rs }, token: t });
  assert.equal((await putPicture(day, rs[0].id, webp(64), t)).status, 200);
  assert.equal((await putPicture(day, rs[1].id, webp(64), t)).status, 200);
  assert.equal((await putPicture(day, rs[2].id, webp(64), t)).status, 507);
  assert.equal((await call(day, "POST", "/v1/records", { body: { records: [request("4")] }, token: t })).status, 200);
});

// FIX.822 (ADR 0223): every answer is one JSON shape, application/json: {"ok": bool, ...fields, "error"?: "..."},
// errors and throws included; only the admin's picture fetch answers bytes.
async function raw(env, method, path, { body, token, headers = {} } = {}) {
  const all = { "cf-connecting-ip": "10.9.9.9", ...headers };
  if (token) all.authorization = `Bearer ${token}`;
  return worker.fetch(new Request(BASE + path, { method, headers: all, body }), env);
}

async function shape(response, fields = []) {
  assert.equal(response.headers.get("content-type"), "application/json");
  const body = JSON.parse(await response.text());
  assert.equal(typeof body, "object");
  assert.equal(body.ok, response.status >= 200 && response.status < 300, `ok for HTTP ${response.status}`);
  if (!body.ok) assert.equal(typeof body.error, "string");
  for (const field of fields) assert.ok(field in body, `${field} in ${JSON.stringify(body)}`);
  return body;
}

test("one answer shape: health, register, records, pictures, export, done, block, not found", async () => {
  const env = freshEnv();
  await shape(await raw(env, "GET", "/v1/health"));
  const reg = await shape(await raw(env, "POST", "/v1/register", { body: '{"client_version":"0.9.0"}' }), ["install_id", "token"]);
  const token = `${reg.install_id}.${reg.token}`;
  await shape(await raw(env, "POST", "/v1/register", { body: "<html>" }));
  const mine = request("shape");
  await shape(await raw(env, "POST", "/v1/records", { body: JSON.stringify({ records: [mine, update("shape")] }), token }),
    ["accepted", "duplicate", "rejected"]);
  await shape(await raw(env, "POST", "/v1/records", { body: "{}", token }));
  await shape(await raw(env, "POST", "/v1/records", { body: "{}" }));
  await shape(await raw(env, "PUT", `/v1/pictures/${mine.id}`, { body: webp(64), token }), ["bytes"]);
  await shape(await raw(env, "PUT", `/v1/pictures/${mine.id}`, { body: new Uint8Array(20), token }));
  await shape(await raw(env, "GET", "/v1/export?after=0", { token: "admin" }), ["records", "next_after"]);
  await shape(await raw(env, "GET", "/v1/export"));
  await shape(await raw(env, "POST", "/v1/admin/done", { body: JSON.stringify({ ids: [mine.id] }), token: "admin" }), ["deleted", "missing"]);
  await shape(await raw(env, "POST", "/v1/admin/block", { body: JSON.stringify({ install_id: reg.install_id }), token: "admin" }));
  await shape(await raw(env, "POST", "/v1/admin/block", { body: JSON.stringify({ install_id: "f".repeat(32) }), token: "admin" }));
  await shape(await raw(env, "GET", "/v1/admin/pictures/" + mine.id));
  await shape(await raw(env, "GET", "/nothing/here"));
  await shape(await raw(freshEnv({ TOKEN_SECRET: "" }), "GET", "/v1/health"));
});

test("a throw is answered with the JSON shape, never Cloudflare's HTML page: the missing taken_updates table", async () => {
  // The live D1 missed migration 0003 (FIX.822): every batch with an update threw and Cloudflare answered HTML.
  const env = freshEnv();
  const token = await register(env);
  env.DB.db.exec("DROP TABLE taken_updates");
  const errors = [];
  const logged = console.error;
  console.error = (...words) => errors.push(words.join(" "));
  try {
    const response = await raw(env, "POST", "/v1/records", { body: JSON.stringify({ records: [update("throws")] }), token });
    assert.equal(response.status, 500);
    const body = await shape(response);
    assert.equal(body.error, "the server had an error");
    const broken = { ...freshEnv(), DB: { prepare() { throw new Error("D1 is down"); } } };
    assert.equal((await raw(broken, "POST", "/v1/register", { body: '{"client_version":"1"}' })).status, 500);
    await shape(await raw(broken, "POST", "/v1/register", { body: '{"client_version":"1"}' }));
  } finally {
    console.error = logged;
  }
  assert.ok(errors.some((line) => line.includes("taken_updates")), errors.join("\n"));
});

test("a full batch of updates asks D1 about taken updates once, not once a record", async () => {
  const env = freshEnv();
  const token = await register(env);
  let queries = 0;
  const prepare = env.DB.prepare.bind(env.DB);
  env.DB.prepare = (sql) => { queries += 1; return prepare(sql); };
  const records = Array.from({ length: MAX_BATCH }, (_, i) => update(`batch ${i}`));
  const result = await call(env, "POST", "/v1/records", { body: { records }, token });
  assert.equal(result.body.accepted.length, MAX_BATCH);
  assert.ok(queries <= MAX_BATCH + 5, `${queries} D1 queries for ${MAX_BATCH} records`);
});

test("oversized streams are cancelled as soon as the byte cap is exceeded", async () => {
  const env = freshEnv();
  const token = await register(env);
  for (const [method, path, status] of [["POST", "/v1/register", 400], ["PUT", "/v1/pictures/" + "a".repeat(32), 413]]) {
    let chunks = 0;
    let cancelled = false;
    const body = new ReadableStream({
      pull(controller) {
        if (++chunks === 6) controller.close();
        else controller.enqueue(new Uint8Array(MAX_PICTURE / 2 + 1));
      },
      cancel() { cancelled = true; },
    });
    const headers = { authorization: "Bearer " + token, "content-length": "3" };
    const response = await worker.fetch(new Request(BASE + path, { method, headers, body, duplex: "half" }), env);
    assert.equal(response.status, status);
    assert.ok(cancelled && chunks < 6);
  }
});

test("zero limits apply before the first registration or picture, and export limits must be positive", async () => {
  const env = freshEnv({ MAX_REGISTER_PER_DAY: "0" });
  assert.equal((await call(env, "POST", "/v1/register", { body: {} })).status, 429);
  env.MAX_REGISTER_PER_DAY = "1";
  const token = await register(env);
  const mine = request();
  await call(env, "POST", "/v1/records", { body: { records: [mine] }, token });
  env.MAX_PICTURES_PER_DAY = "0";
  assert.equal((await putPicture(env, mine.id, webp(64), token)).status, 507);
  for (const limit of ["0", "-1", "3x"]) {
    assert.equal((await call(env, "GET", "/v1/export?limit=" + limit, { token: "admin" })).status, 400);
  }
});

async function pictureFixture() {
  const env = freshEnv();
  const token = await register(env);
  const mine = request();
  await call(env, "POST", "/v1/records", { body: { records: [mine] }, token });
  const done = () => call(env, "POST", "/v1/admin/done", { body: { ids: [mine.id] }, token: "admin" });
  return { env, token, mine, done };
}

test("a late picture cannot replace the winning upload or count it twice", async () => {
  const { env, token, mine } = await pictureFixture();
  const store = env.PICTURES.put.bind(env.PICTURES);
  env.PICTURES.put = async (...args) => {
    env.PICTURES.put = store;
    assert.equal((await putPicture(env, mine.id, webp(80), token)).status, 200);
    return store(...args);
  };
  const lost = await putPicture(env, mine.id, webp(40), token);
  assert.equal(lost.body.duplicate, true);
  assert.equal(lost.body.bytes, 80);
  assert.deepEqual([...env.PICTURES.objects.values()].map((value) => value.length), [80]);
  assert.equal((await env.DB.prepare("SELECT count FROM registrations WHERE ip_hash = 'pictures'").first()).count, 1);
});

test("finishing a request mid-upload leaves no picture", async () => {
  const { env, token, mine, done } = await pictureFixture();
  const store = env.PICTURES.put.bind(env.PICTURES);
  env.PICTURES.put = async (...args) => { await done(); return store(...args); };
  assert.equal((await putPicture(env, mine.id, webp(40), token)).status, 404);
  assert.equal(env.PICTURES.objects.size, 0);
});

test("repeating done retries a failed removal", async () => {
  const { env, token, mine, done } = await pictureFixture();
  await putPicture(env, mine.id, webp(40), token);
  const remove = env.PICTURES.delete.bind(env.PICTURES);
  env.PICTURES.delete = async () => { throw new Error("offline"); };
  assert.equal((await done()).status, 500);
  env.PICTURES.delete = remove;
  assert.equal((await done()).status, 200);
  assert.equal(env.PICTURES.objects.size, 0);
});

test("expired writes are swept without discarding attached or ongoing uploads", async () => {
  const { env, token, mine } = await pictureFixture();
  const key = "pictures/abandoned.webp";
  await env.DB.prepare("INSERT INTO picture_cleanup VALUES (?, 1), ('pending', unixepoch() + 600)").bind(key).run();
  await env.PICTURES.put(key, webp(40));
  await env.PICTURES.put("pending", webp(40));
  assert.equal((await putPicture(env, mine.id, webp(80), token)).status, 200);
  assert.equal(env.PICTURES.objects.has(key), false);
  assert.equal(env.PICTURES.objects.has("pending"), true);
  assert.equal(env.PICTURES.objects.size, 2);
});

test("an ambiguous attachment error keeps the committed object and retry is idempotent", async () => {
  const { env, token, mine } = await pictureFixture();
  const prepare = env.DB.prepare.bind(env.DB);
  env.DB.prepare = (sql) => {
    const statement = prepare(sql);
    if (!sql.startsWith("UPDATE records SET picture =")) return statement;
    return { bind: (...params) => ({ async run() {
      await statement.bind(...params).run();
      throw new Error("reply lost");
    } }) };
  };
  assert.equal((await putPicture(env, mine.id, webp(80), token)).status, 500);
  env.DB.prepare = prepare;
  assert.equal((await putPicture(env, mine.id, webp(40), token)).body.bytes, 80);
  assert.equal(env.PICTURES.objects.size, 1);
});

test("administrator credentials use fixed-width comparisons for all supplied lengths", async () => {
  const env = freshEnv();
  const widths = [];
  const original = Object.getOwnPropertyDescriptor(crypto.subtle, "timingSafeEqual");
  Object.defineProperty(crypto.subtle, "timingSafeEqual", { configurable: true, value(left, right) {
    widths.push([left.byteLength, right.byteLength]);
    return Buffer.from(left).equals(Buffer.from(right));
  } });
  try {
    for (const token of ["a", "adminmore", "Admin", "admin"]) {
      const result = await call(env, "GET", "/v1/export", { token });
      assert.equal(result.status, token === "admin" ? 200 : 401);
    }
    assert.deepEqual(widths, Array(4).fill([32, 32]));
    env.ADMIN_TOKEN = "";
    assert.equal((await call(env, "GET", "/v1/export")).status, 401);
  } finally {
    if (original) Object.defineProperty(crypto.subtle, "timingSafeEqual", original);
    else delete crypto.subtle.timingSafeEqual;
  }
});

const LOOK = "ab".repeat(16);
const putLook = (env, token, name, avatar) => call(env, "PUT", "/v1/looks", { body: { name, avatar }, token });
const looksOf = async (env, token) => (await call(env, "GET", "/v1/looks", { token })).body.looks;

test("a look is seen by every install, the newest word wins, and leaving takes only one's own away", async () => {
  const env = freshEnv();
  const mine = await register(env);
  const other = await register(env, "10.0.0.2");
  assert.equal((await putLook(env, mine, LOOK, "dwarf--warrior--male--01")).status, 200);
  assert.deepEqual(await looksOf(env, other), { [LOOK]: "dwarf--warrior--male--01" });
  assert.equal((await putLook(env, other, LOOK, "elf--cleric--male--01")).status, 200);
  assert.equal((await putLook(env, mine, "cd".repeat(16), "dwarf--warrior--male--01")).status, 200);
  assert.deepEqual(await looksOf(env, mine), { [LOOK]: "elf--cleric--male--01", ["cd".repeat(16)]: "dwarf--warrior--male--01" });
  assert.equal((await call(env, "DELETE", "/v1/looks", { token: mine })).body.deleted, 1);
  assert.deepEqual(await looksOf(env, mine), { [LOOK]: "elf--cleric--male--01" });
});

test("the list is in the order of the names and a full one fits what the game reads", async () => {
  const env = freshEnv();
  const token = await register(env);
  for (const name of ["ff", "00", "88"]) await putLook(env, token, name.repeat(16), "elf--01");
  assert.deepEqual(Object.keys(await looksOf(env, token)), ["00", "88", "ff"].map((name) => name.repeat(16)));
  const longest = "a".repeat(40);
  assert.equal((await putLook(env, token, LOOK, longest + "a")).status, 400);
  assert.equal((await putLook(env, token, LOOK, longest)).status, 200);
  const full = Object.fromEntries(Array.from({ length: MAX_LOOKS }, (_, at) => [at.toString(16).padStart(32, "0"), longest]));
  assert.ok(JSON.stringify({ ok: true, looks: full }).length < 256 * 1024);
});

test("looks need an install, a scrambled name and an avatar's id, and a blocked install's are not shown", async () => {
  const env = freshEnv();
  const token = await register(env);
  for (const method of ["GET", "PUT", "DELETE"])
    assert.equal((await call(env, method, "/v1/looks", { body: method === "PUT" ? { name: LOOK, avatar: "elf--01" } : undefined })).status, 401);
  for (const [name, avatar] of [["Idwar", "elf--01"], [LOOK, "../../x"], [LOOK, ""], [LOOK, 7], [[LOOK], "elf--01"], [undefined, undefined]])
    assert.equal((await putLook(env, token, name, avatar)).status, 400);
  await putLook(env, token, LOOK, "elf--01");
  await call(env, "POST", "/v1/admin/block", { body: { install_id: token.split(".")[0] }, token: "admin" });
  assert.deepEqual(await looksOf(env, await register(env, "10.0.0.3")), {});
});

test("an install gives a limited number of looks a day and in all", async () => {
  const env = freshEnv({ MAX_LOOK_CHANGES_PER_DAY: "3" });
  const token = await register(env);
  for (const status of [200, 200, 200, 429]) assert.equal((await putLook(env, token, LOOK, "elf--01")).status, status);
  const wide = freshEnv();
  const many = await register(wide);
  for (let at = 0; at < 40; at++) assert.equal((await putLook(wide, many, at.toString(16).padStart(32, "0"), "elf--01")).status, 200);
  assert.equal((await putLook(wide, many, LOOK, "elf--01")).status, 413);
  assert.equal((await putLook(wide, many, "0".repeat(32), "elf--02")).status, 200);
});
