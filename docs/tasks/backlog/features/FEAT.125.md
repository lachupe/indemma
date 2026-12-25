---
id: "FEAT.125"
kind: "feature"
status: "superseded"
priority: "P2"
area: "session/data"
legacy_id: "FEAT.125"
owner: "unassigned"
closed: "2026-12-25"
superseded_by: "FEAT.405"
---

# FEAT.125 — Finds from every machine and every player: examines, looks and requests gathered in one place
## Request

The user, 2026-10-27, while choosing which mobs get new Tripo Studio models: "I play on two machines, so this needs to
be somehow put together? ... if others will play, I might be getting additional data, even things like mrequest. How
can we make it happen that other players send us requests? Send us examining data? That all this gets collected
centrally and then put together or processed?"

## Goal and scope

What the client learns from the game (collector and hand examines of mobs, objects and items, `look <dir>` replies,
and map requests) reaches one place, and that place feeds the databases. There are two stages; stage 1 stands alone.

**Stage 1: the user's own machines.** Today each machine's client writes its finds straight into its checkout's
`data/mobs/mobs.json`, `data/items/items.json` and `data/world/exits.json` (`DataRoot`, `MobDatabase.save_file()`).
Two machines that both add the same mob give a JSON merge conflict. Instead:

- Every find is also appended as one record to an add-only file per install,
  `data/finds/<install-id>/<date>.jsonl`. Each record holds the kind (mob, item, object, exit, request), key, command,
  verbatim reply, date, client version, MUME room id where known, and install id.
- `tools/finds.py merge` folds all finds files into the three databases, idempotently: duplicates are dropped by key
  and the reply's hash, and a longer description wins, as `MobDatabase` already rules.
- Committing finds files from both machines never conflicts, because each machine writes only its own folder.

**Marked, not auto-examined (the user, 2026-10-27).** Players, not the collector, do the looking: "We can instead
'mark' mobs and items and objects for 'examining' and allow players hunt such non-examined mobs down."

- Anything with no description yet (a mob, an object in the room, an item carried or worn) carries a small, quiet
  mark: a glyph on the nameplate, in the room panel's line and in the inventory. It follows the restrained-text
  rules and adds no play tooltip.
- A hand `examine` of a marked thing files the reply through the same `ExamineCapture` the collector uses, and the
  mark goes away. The client sends nothing on its own, so MUME's rules on automated commands no longer stand in
  the way of other players.
- A "Wanted" list (menu or journal) shows what is still unexamined near the player and in which zones, ordered by
  how often players meet it (`storage/mob-models-2026-10-26/mine.tsv` to start). It shows a player's own count of
  firsts.
- The marks come from the merged databases the client ships with (stage 1) and, once stage 2 runs, from a list the
  endpoint publishes, so a thing someone else has examined loses its mark at the next update.
- The automatic collector stays as a developer option (Developer › Collect descriptions) for the user's own play.
- Right click examines and shows it (the user, 2026-10-27: "Right click should send out examine and this one may as
  well be shown to the user. No need to filter. We can probably then remove the examine removal mechanics"):
  - Right on a mob or a player (`play:Right on mob`/`on player`, today `#examine_dialog`) still opens the details
    dialog. Its `examine` now counts as the player's own command: echoed, with the reply shown in the Log like a
    typed one, and filed through `ExamineCapture`. This is the main way of hunting a mark.
  - Remove the swallowing of examine replies: `AutoCommands.note_look()`/`expect_reply()`/`swallows()` and its
    `SWALLOW_MS` matching (FIX.213 and FIX.237 parts), `Contexts.Commands._note_auto_look`, and the
    `collector.asked -> expect_reply` link in `session_controller.gd`. The collector's own looks then show in the
    Log too, still under their "· examining X (auto: collector)" line. The quiet reads that MMapper hides
    (`MMapper.Input.Quiet`) are not examines and stay as they are.
  - Objects and items examine too (the user, 2026-10-27: "Yes, right click on objects and items examines them too;
    move take to another binding"). `play:Right on item` becomes an examine of that very thing (`examine 2.sword`),
    shown in the Log the same way. It applies to the ground-loot pictures, the room's objects (a chest or a corpse
    included, whose right click is the room menu's today) and the inventory's items. Right click on empty ground stays
    the room menu's.
  - Take moves to `play:Double Left on item` (`#take $item`): a double click picks up, a single left click still
    opens the card. `CommandRunner.right_click()`'s pictures-only rule for Right on item goes; a player's own
    binding still wins.

**Stage 2: other players (opt-in).**

- A "Share what I find" setting, off by default, uploads the same records over HTTPS in batches. The records never
  carry communication (tells, says, narrates, emotes), passwords or other characters' names.
- The endpoint is small and free at this scale: a Cloudflare Worker with D1 (Stage 2 plan below). It keeps an
  install key and a rate limit per install. The client holds no repository or admin credentials.
- Before the endpoint exists, a player can export a finds bundle from the menu and send it by hand (Discord, mail).
  `tools/finds.py import BUNDLE` takes it like the endpoint's data.
- `tools/finds.py pull` fetches new records. A description reported identically by two installs is trusted and
  merged. A single report waits for the user's review (`tools/finds.py review`). Requests go into the map-edit intake
  (`docs/mapedit-requests.md`).

### Stage 2 plan (2026-11-06): one Cloudflare Worker with D1

Built on branch `feat/125-central-collect`: the Worker (`services/requests-worker/`), its tests over a local D1, and
`tools/finds.py pull`. Not built: the client's sharing (below), the account and deploy (the user's steps in
`services/requests-worker/README.md`).

**Identity and what is private.** One record per find or request:

| Field | Value | Private? |
|---|---|---|
| `id` | the client's random 32 hex (a request's `request_id`), so a retried upload is a no-op | no |
| `install_id` | 32 hex made by the Worker at registration, with an HMAC token; random, not tied to the machine | yes: never in a committed file, only an 8-character tag |
| `character` | the MUME character the session logged in as ("" when unknown); letters only | yes: stays in the raw records in `keep/`, never in a ticket |
| `client_version` | the client's version string | no |
| `map_sha256` | the loaded map's hash (`catalogue.source_hash`, the store's current map from `map.conf`) | no |
| `world_key` | the world pack's bake key (its `manifest.json` stamp, `bake/manifest.py`) | no |
| `kind`, `created_at`, `payload` | request (the mrequest file as saved), examine, look, exit (stage 1's finds record) | no |

The Worker keeps no IP address: registration counts addresses by a salted hash that changes daily and is deleted
after two days. Nothing carries a MUME account name or password; the client's privacy filter (no tells, says,
narrates, emotes, other characters' names) runs before upload.

**Abuse limits.** A per-install token (`Authorization: Bearer <install_id>.<hmac>`); 20 new installs per address a day
and 200 overall; 60 records an hour and 300 a day per install, 5,000 a day overall (past that: HTTP 429 with
`retry` per record); at most 25 records and
256 KB per upload, 16 KB per record; a request needs a 1–4096 character description; more than 3 web links in a
record is spam; the same kind and text from one install is a duplicate; `POST /v1/admin/block` stops an install.
Everything is reviewed before it reaches a database: requests go through MAPEDIT triage, finds wait for two
installs or the user (above).

**Storage: D1.** SQL gives the export cursor (`seq`), the per-install counts for the rate limits and uniqueness for
retries in one place. KV's free tier allows only 1,000 writes a day and is eventually consistent, so its counts
would be loose; R2 holds blobs with no queries and wants a card on file. D1's free tier (5 GB, 5 M rows read and
100 k written a day) is far above a few hundred players.

**Worker API.** `POST /v1/register` → `{install_id, token}`; `POST /v1/records` `{records: [...]}` →
`{accepted, duplicate, rejected}`; `GET /v1/export?after=SEQ&limit=500` with the admin token → `{records, next_after}`;
`POST /v1/admin/block`; `GET /v1/health`. Later, when marks use it: a public `GET /v1/described` list (the published
list of examined things, above).

**Fetch and process.** `python3 tools/finds.py pull` pages the export from its cursor into
`<keep>/finds/remote/`: `records/<date>.jsonl` (append-only, the raw evidence), `mapedit-inbox/<request_id>.json`
(the client's mrequest shape plus a `remote` block: install tag, client version, world key, arrival) and
`cursor.json`, advanced only after the files are written. A pulled request waits for Claude's review (the user,
2026-11-07: "I would like the mapedits to go through your control first, not land as mapedits right away"):
`finds.py review` lists them, `accept ID --write` files one through `tools/mapedit_inbox.py import` (the existing
intake, so it becomes a MAPEDIT ticket exactly like a local one), `reject ID --reason=...` sets it aside;
`reviewed.json` keeps each verdict. A
request whose map hash differs from the current map is filed anyway; the snapshot rules of
`docs/mapedit-requests.md` decide at processing. Finds stay in the records files until stage 1's `finds.py merge`
reads them (the same command grows `merge`, `import`, `review`).

**Client side.** Built 2026-11-07 for map requests (`src/runtime/features/finds_share.gd`, the setting "Share map
requests"; `world_key` is still sent empty); finds follow once stage 1's writer exists.

- A setting "Share what I find", off by default, with one line saying what is sent; nothing leaves the machine
  while it is off.
- On turning it on, the client registers once and keeps `install_id` and token in `user://share/install.cfg`.
- Senders: the mrequest writer (`src/runtime/features/edit/mapedit_request.gd`, after `saved to …`) and stage 1's
  finds writer each copy their record into an outbox, `user://share/outbox/<id>.json`. One `ShareUploader` node sends
  the outbox in batches of 25 on start, after each new record (debounced) and every 10 minutes; a 2xx answer deletes
  the accepted and duplicate files, a 429 or a network error keeps them and backs off (1, 5, 30 minutes). Rejected
  records move to `user://share/rejected/` with the reason. Offline play just grows the outbox.
- Default address: the deployed Worker's, from a committed client setting; `INDEMMA_FINDS_URL` overrides it for
  `test/local_server.js`.
- The user's own two machines turn it on too; their records arrive like any player's.
- Test: a client smoke test over a fake HTTP answer (outbox written, accepted files deleted, 429 kept); the
  privacy test over captured transcripts (Acceptance).

## Acceptance

- Stage 1: playing on both machines and committing both finds folders merges into one `mobs.json` with no hand
  conflict resolution. `merge` run twice changes nothing.
- Stage 1: none of the 42 examines already in `mobs.json` is lost.
- A right click on a mob, an object or an item examines it; a double left click on loot takes it.
- A right-click examine shows its echo and reply in the Log, and no examine reply is hidden from the Log
  any more (the swallowing code is gone, its tests removed or turned).
- Marks: a thing with no description shows its mark; a hand examine files it and the mark goes; the client sends no
  look of its own unless the developer collector is on.
- Stage 2: with sharing off, nothing leaves the machine. A shared record contains no communication or other
  characters' names (a test over captured transcripts).
- Stage 2: an exported bundle and an uploaded batch import to the same result.

## Validation

`tools/finds.py` unit tests (merge idempotent, two-install conflict-free, privacy filter). A client smoke test for
the record writer. For stage 2, a dry run against a local Worker (`wrangler dev`).

## Decisions and evidence

- Evidence, 2026-10-27:
  - The collector works: 42 mobs carry `sources.examined` descriptions in `mobs.json`, the newest from 2026-10-11, the
    same on both machines.
  - The arch release's `play.sh` writes into `~/mume/indemma` (`--data-root`).
  - Of the 100 most-met mobs in the user's logs (`storage/mob-models-2026-10-26/`), 54 have a game description, from
    MumeDB, the logs or the client.
- Open questions:
  - MUME's rules on automated commands: settled for other players by marking instead of auto-examining (above); the
    collector stays a developer option.
  - Whether to give back to MumeDB (players' shared database), or refresh our import of it (308 mobs today), before
    building stage 2.
- Related: FEAT.110 (Tripo player bodies); the mob model batch chosen from these logs.

## Handoff / resume

Updated: 2026-10-27 CET
Commit: branch claude/feat125-examine-goal (slice 1 b53e067da..; slice 2 34bc7221a, efaf260c0)
Implemented:
- Slice 1: Right on item is `#examine $item` (loot pictures, chests, corpses); Double Left on item is `#take $item`;
  the details dialog's examine is the player's own; AutoCommands' reply swallowing removed. Inventory items keep
  their right-click actions menu.
- Slice 2: the mark (the user: "A small muted glyph (like a magnifier or a dot) after the name on the nameplate and in
  the room panel"). MobDatabase.described() (any source: this client's examine, MumeDB's);
  RoomOccupants.unexamined()/mark_one()/mark_all(); Nameplate.mark, a muted "•" hung on the name's label past its last
  line; the room panel row's tail. A description learnt takes the mark off (mob_db.changed).
Validation: quick_gate on arch PASSED at efaf260c0 (examine_marks, nameplate_wrap, collector, mob_panel,
examine_popup, quiet_looks, loot_dialog, architecture, scripts_compile, overlay_source; logs
~/mume/storage/tmp/indemma-gate-3524714 on arch). Not tried live: how the dot looks in play, the double click on loot.
Stage 2, 2026-11-06, branch feat/125-central-collect: the plan above; the Worker (services/requests-worker/) with
node tests over a local D1 (9 pass on arch); tools/finds.py pull with tests/test_finds_pull.py (4 pass on arch); an
end-to-end run on arch (local Worker, register, upload a request and an examine, pull, mapedit_inbox list) worked.
Deployed by the user 2026-11-07 at https://mume3d-finds.mume3d.workers.dev (database id in wrangler.toml).
Client 2026-11-07: FindsShare sends saved mrequests (finds_share_smoke, mapedit_request_smoke pass; quick gate on arch
all 32 Godot tests pass, only test_landing red as on main). Release indemma-release-2026-11-07-1e5503c9 on arch has it.
Next action: the Wanted list (what is still unexamined near the player, by how often it is met); then stage 1, the
finds writer
Blockers / unverified: none
Proposed TODO / changelog text: FEAT.125 slices 1-2: a right click examines mobs, players, loot, chests and corpses in
the open (reply in the Log, filed as a description); take is a double left click; no examine reply is hidden any more;
a creature nobody has examined carries a small muted dot after its name on its plate and its room row.

## Refresh 2026-12-22

The sending half is FEAT.405 (the missing senders). Left here: the Wanted list only.

## Superseded 2026-12-25 by FEAT.405

merged into FEAT.405 on the user's word of 2026-12-25
