# mume3d-finds: the Worker that gathers players' map requests and play updates (FEAT.125 stage 2, FEAT.417)

A Cloudflare Worker over one D1 database, the one queue of players' map requests (FEAT.279). Clients whose player
ticked a part of the data collection program (FEAT.281, FEAT.880) upload their `mrequest`s (the only place a request goes, FEAT.280) and
play updates; Claude reads them with `tools/finds.py`, files the requests it accepts after review as MAPEDIT tickets, and each
record is deleted on the Worker once processed (`POST /v1/admin/done`). The plan,
the record format and the limits are in `docs/tasks/backlog/features/FEAT.125.md` (Stage 2 plan).

| File | What |
|---|---|
| `src/index.js` | The Worker: register, upload, export, done (delete), block |
| `migrations/0001_init.sql` | The D1 tables |
| `migrations/0002_pictures.sql` | FEAT.363: the records' picture column (bytes; the picture itself is in R2) |
| `migrations/0003_taken_updates.sql` | FEAT.417: the ids of the updates the project has taken |
| `migrations/0004_picture_ownership.sql` | Apply before deploying this Worker. Each upload has a unique key. D1 records pending cleanup before writing R2, transfers ownership on attachment and queues removal on deletion. Later uploads and done calls collect failed deletions and abandoned writes older than one day. |
| `migrations/0005_looks.sql` | FEAT.872: the avatar each character is seen with |
| `wrangler.toml` | Name, D1 binding, limits; the database id is filled in at setup |
| `test/worker.test.js` | The Worker's rules over a local D1 (`node --test test/*.test.js`, Node 22.5+) |
| `test/d1_sqlite.js` | That local D1: Node's built-in sqlite, no downloads |
| `test/r2_memory.js` | A local R2 in memory for the pictures |
| `test/local_server.js` | The Worker on a local port for `tools/finds.py pull` without wrangler |

## Local runs (no account)

```sh
cd services/requests-worker
node --test test/*.test.js
node test/local_server.js 8787          # admin token "local-admin"
INDEMMA_FINDS_ADMIN_TOKEN=local-admin python3 tools/finds.py --out /tmp/finds pull --url http://127.0.0.1:8787
```

## Setup by hand (the user; Claude does none of this)

Claude never creates the account, logs in or sees the secrets. Every step below is yours. Each command runs in
`services/requests-worker/`; `npx wrangler` fetches the official `wrangler` package the first time.

1. **Account.** Sign up at dash.cloudflare.com (the free plan is enough; no card is needed for Workers and D1).
2. **Log in.** `npx wrangler login`. A browser window asks you to allow wrangler.
3. **Database.** `npx wrangler d1 create mume3d-finds`. Copy the printed `database_id` into `wrangler.toml` and commit
   that line (the id is no secret). Done 2026-11-07 for the deployed Worker.
4. **Tables.** `npx wrangler d1 migrations apply mume3d-finds --remote`.
5. **Secrets.** Make two long random strings, for example with `openssl rand -hex 32`, and set them:
   `npx wrangler secret put TOKEN_SECRET`, then `npx wrangler secret put ADMIN_TOKEN`. Keep a copy of the admin token
   in `~/.config/indemma/finds-admin-token` (mode 600) on the machine that runs `tools/finds.py pull`. Never commit either.
6. **Deploy.** `npx wrangler deploy`. It prints the address, `https://mume3d-finds.<your-subdomain>.workers.dev`.
7. **Check.** `curl https://mume3d-finds.<your-subdomain>.workers.dev/v1/health` answers `{"ok":true}`.
8. **Tell Claude the address** (it is no secret). It goes into the client's default share address and into
   `INDEMMA_FINDS_URL` for `tools/finds.py pull`.

To try it locally with real wrangler first: put `TOKEN_SECRET=...` and `ADMIN_TOKEN=...` lines in `.dev.vars` (git-ignored),
`npx wrangler d1 migrations apply mume3d-finds --local`, then `npx wrangler dev`.

## Record kinds (FEAT.417)

Two kinds: `request` (a map request) and `update` (an entry the player's client learned). An update's payload is
`{store: "items" | "exits" | "mobs" | "rooms", key, entry}`: `key` a string of 1-512 characters, `entry` a JSON object, the whole
payload within `MAX_PAYLOAD`. The old kinds `examine`, `look`, `exit` were never posted and are refused. `tools/finds.py pull`
stores updates like any find; `tools/finds.py updates` reviews them and `apply-updates` merges the taken ones into the data
(skill indemma-apply-finds). An update's id is its content's (the store, the key and the entry without its day stamps),
and the Worker keeps the ids of the updates marked done (`taken_updates`, migration 0003, ids only): the same knowledge
from another install later is a duplicate, never stored again. After changing the Worker (the user's step):
`cd services/requests-worker && npx wrangler d1 migrations apply mume3d-finds --remote && npx wrangler deploy`.
Then `npx wrangler d1 migrations list mume3d-finds --remote` must list none to apply: on 2026-12-02 the Worker was
deployed without 0003, every batch with an update threw on the missing table and Cloudflare answered its HTML error page,
so no update was ever taken (FIX.822).

Every answer is JSON (`application/json`) of one shape: `{"ok": bool, ...the route's fields, "error"?: "..."}`, `ok`
true for a 2xx; a throw anywhere is caught at the top and answered `500 {"ok": false, "error": "the server had an
error"}`, its cause in `npx wrangler tail uploads` (FIX.822, ADR 0223). Only `GET /v1/admin/pictures/<id>` answers bytes.

## Looks (FEAT.872)

The avatar a player chose, for every other player who uses Indemma and shares theirs. Each route takes
the install token.

| Route | What |
|---|---|
| `GET /v1/looks` | `{looks: {name: avatar}}`, the newest 3000, without those of blocked installs |
| `PUT /v1/looks` | `{name, avatar}`: the newest word on a name wins, whichever install says it |
| `DELETE /v1/looks` | every look this install gave (the avatar unticked) |

`name` is 32 hex characters of the SHA-256 of `indemma-look|` and the character's name in lower case, never the name itself.
Who already knows a name can check it, so this hides names from a reader of the list and is no secret. The game takes
the whole list, so the server is never asked about a player somebody met. The list is in the order of the names and holds no time, so nothing in it says when a look was given. Limits: 40
names per install, `MAX_LOOK_CHANGES_PER_DAY` changes. Anybody can claim any name; `POST /v1/admin/block` takes an
install's looks out of the list.

## Frame records of a performance report

A performance report (a record of kind `request` whose `payload.kind` is `run_report`) may carry the client's frame
records: gzip bytes on the same route, bucket, size cap and counts as a picture, deleted with the record. The Worker takes
only gzip for such a report and only WebP for a map request; it answers 415 otherwise. No migration is needed, only a
deploy. Until then the client's upload is refused with 415 and the report arrives without its frame records.
`tools/finds.py pull` stores them as `run-reports/telemetry/<id>.jsonl.gz` before it deletes the report, and leaves a
report whose frame records are still on their way on the Worker for up to a day.

## Pictures (FEAT.363)

A map request may carry one picture of the player's view, kept in the R2 bucket `mume3d-request-pictures` (binding
`PICTURES`) and deleted with its record. The steps to turn it on (bucket, migration, deploy) are in
`docs/mapedit-requests.md`, Deploy.

## Day to day

- **After a change to `src/index.js`, redeploy** (`npx wrangler deploy`, the user's step): `tools/finds.py` needs
  `POST /v1/admin/done` (FEAT.279, 2026-11-14); until then accept and reject stop with HTTP 404 and delete nothing.
- `python3 tools/finds.py pull` stores the finds and deletes them on the Worker, and deletes requests already filed as
  tickets; the other requests wait. Claude reads them with `review` and files the
  sensible ones with `accept ID --write` (a MAPEDIT ticket) or sets them aside with `reject ID --reason=...`.
- A spamming install: `curl -X POST -H "authorization: Bearer $ADMIN_TOKEN" -d '{"install_id":"..."}' URL/v1/admin/block`
  (`"blocked": false` lifts it).
- Free-tier headroom: D1 allows 5 GB, 5 million rows read and 100,000 rows written a day. The limits in `wrangler.toml`
  (per install, each kind counted apart: 200 requests an hour and 1,000 a day, 60 updates an hour and 300 a day; 5,000
  records a day overall; 20 new installs a day per address, 200 overall) keep it well inside that; change them there and
  redeploy. A kind at its limit never refuses the other kind in the same upload; the refused records come back as
  `rejected` with `retry` under a 429.
