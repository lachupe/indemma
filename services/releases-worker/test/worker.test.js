// The releases Worker's answers over a stand-in bucket: whole object, ranges (206, open-ended, suffix), 416, HEAD,
// 304, 404 (absent, outside delta/, an unsafe name), 405, cache headers.
//   node --test test/*.test.js
import { test } from "node:test";
import assert from "node:assert/strict";
import worker, { parseRange, shortLived } from "../src/index.js";
import { RangeR2 } from "./r2_ranges.js";

const BASE = "http://releases.test";

function env() {
  const bucket = new RangeR2();
  bucket.put("delta/manifest.json", '{"kind":"delta"}');
  bucket.put("delta/manifest-linux.x86_64.json", '{"kind":"delta"}');
  bucket.put("delta/world.pck.abcdef012345.zst.0", "0123456789");
  bucket.put("other/secret.txt", "no");
  return { BUCKET: bucket };
}

async function call(path, { method = "GET", headers = {} } = {}, environment = env()) {
  const response = await worker.fetch(new Request(BASE + path, { method, headers }), environment);
  return { status: response.status, headers: response.headers, text: method === "HEAD" ? "" : await response.text() };
}

const CHUNK = "/delta/world.pck.abcdef012345.zst.0";

test("the whole object, with its length, etag and a year's immutable cache", async () => {
  const got = await call(CHUNK);
  assert.equal(got.status, 200);
  assert.equal(got.text, "0123456789");
  assert.equal(got.headers.get("content-length"), "10");
  assert.equal(got.headers.get("accept-ranges"), "bytes");
  assert.ok(got.headers.get("etag"));
  assert.match(got.headers.get("cache-control"), /immutable/);
});

test("the manifest is cached a minute only", async () => {
  const got = await call("/delta/manifest.json");
  assert.equal(got.status, 200);
  assert.equal(got.headers.get("cache-control"), "public, max-age=60");
});

test("each platform's manifest is cached a minute only; chunk names are not manifests", async () => {
  const got = await call("/delta/manifest-linux.x86_64.json");
  assert.equal(got.status, 200);
  assert.equal(got.headers.get("cache-control"), "public, max-age=60");
  for (const name of ["manifest.json", "manifest.json.sig", "manifest-macos.universal.json",
    "manifest-windows.x86_64.json.sig"]) {
    assert.ok(shortLived(name), name);
  }
  for (const name of ["world.pck.abcdef012345.zst.0", "manifest.json.zst.0", "manifest-.json", "xmanifest.json"]) {
    assert.ok(!shortLived(name), name);
  }
});

test("a range gives 206 with Content-Range; open-ended and suffix ranges too", async () => {
  let got = await call(CHUNK, { headers: { range: "bytes=2-4" } });
  assert.equal(got.status, 206);
  assert.equal(got.text, "234");
  assert.equal(got.headers.get("content-range"), "bytes 2-4/10");
  assert.equal(got.headers.get("content-length"), "3");
  got = await call(CHUNK, { headers: { range: "bytes=7-" } });
  assert.equal(got.status, 206);
  assert.equal(got.text, "789");
  assert.equal(got.headers.get("content-range"), "bytes 7-9/10");
  got = await call(CHUNK, { headers: { range: "bytes=-3" } });
  assert.equal(got.status, 206);
  assert.equal(got.text, "789");
  assert.equal(got.headers.get("content-range"), "bytes 7-9/10");
});

test("a range past the end is 416 with the size", async () => {
  const got = await call(CHUNK, { headers: { range: "bytes=10-" } });
  assert.equal(got.status, 416);
  assert.equal(got.headers.get("content-range"), "bytes */10");
});

test("HEAD answers the headers without a body", async () => {
  const got = await call(CHUNK, { method: "HEAD" });
  assert.equal(got.status, 200);
  assert.equal(got.headers.get("content-length"), "10");
  assert.equal((await call("/delta/nothing", { method: "HEAD" })).status, 404);
});

test("a matching If-None-Match is 304", async () => {
  const environment = env();
  const first = await call(CHUNK, {}, environment);
  const again = await call(CHUNK, { headers: { "if-none-match": first.headers.get("etag") } }, environment);
  assert.equal(again.status, 304);
  assert.equal(again.text, "");
});

test("absent objects, paths outside delta/ and unsafe names are 404; other methods 405", async () => {
  assert.equal((await call("/delta/missing.zst.0")).status, 404);
  assert.equal((await call("/other/secret.txt")).status, 404);
  assert.equal((await call("/delta/..%2Fother%2Fsecret.txt")).status, 404);
  assert.equal((await call("/delta/")).status, 404);
  assert.equal((await call("/")).status, 404);
  const put = await call(CHUNK, { method: "PUT" });
  assert.equal(put.status, 405);
  assert.equal(put.headers.get("allow"), "GET, HEAD");
  assert.equal((await call(CHUNK, { method: "DELETE" })).status, 405);
});

test("Range headers it does not serve fall back to the whole object", async () => {
  assert.equal(parseRange("bytes=0-1,4-5"), null);
  assert.equal(parseRange("items=0-1"), null);
  assert.equal(parseRange("bytes=5-2"), null);
  assert.equal(parseRange("bytes=-0"), "bad");
  assert.equal((await call(CHUNK, { headers: { range: "bytes=0-1,4-5" } })).status, 200);
});

test("bad percent escapes never reach storage", async () => {
  for (const method of ["GET", "HEAD"]) {
    assert.equal((await call("/delta/%E0%A4", { method }, {})).status, 404);
  }
});

test("conditional responses distinguish validators for GET and HEAD", async () => {
  const environment = env();
  const etag = (await call(CHUNK, {}, environment)).headers.get("etag");
  for (const method of ["GET", "HEAD"]) {
    for (const [headers, expected] of [
      [{ "if-match": '"different"' }, 412],
      [{ "if-match": "W/" + etag }, 412],
      [{ "if-match": '"other", ' + etag }, 200],
      [{ "if-match": "*" }, 200],
      [{ "if-none-match": "*" }, 304],
      [{ "if-none-match": "W/" + etag }, 304],
      [{ "if-match": '"different"', "if-none-match": etag }, 412],
      [{ "if-none-match": etag, range: "bytes=999-" }, 304],
    ]) {
      const got = await call(CHUNK, { method, headers }, environment);
      assert.equal(got.status, expected, JSON.stringify({ method, headers }));
      if (expected !== 200) assert.equal(got.text, "");
    }
  }
});

test("storage faults do not masquerade as invalid ranges", async () => {
  const environment = env();
  environment.BUCKET.get = async () => { throw new Error("unavailable"); };
  for (const headers of [{}, { range: "bytes=0-3" }]) {
    assert.equal((await call(CHUNK, { headers }, environment)).status, 503);
  }
  environment.BUCKET.head = environment.BUCKET.get;
  assert.equal((await call(CHUNK, { method: "HEAD" }, environment)).status, 503);
});
