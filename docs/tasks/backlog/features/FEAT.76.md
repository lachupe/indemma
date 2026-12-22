---
id: "FEAT.76"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.76"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.76 — Map-edit sessions: long-running, batched, Opus-coordinated
## Goal and scope

A map-edit session the user and the agents run together over hours. The user walks a zone in the game and files
requests one after another (`mrequest`, or in chat). The agents work through them in batches, and nothing is baked,
gated or landed until the user says the pack is done. Owned paths: the session runner and kit (tools/ and
docs/kits/), the map-edit tool from optimization package K1 (`tools/mapedit.py`, built on `tools/place_by_hand.py`
and `geo.gd`), and the batch rules in docs/agent-workflow.md. It builds on PLAN.md row K1 and the existing
small-map-edit batch rules.

Shape (the user, 2026-10-21):
- A few workers at most (2-3), never 20 in parallel.
- Each worker takes several map edits at once, so the start-up cost (reading the overlay format, the zone and the
  rules) is paid once per batch, not once per edit.
- Workers are Sonnet. One Opus session coordinates: it groups requests, settles ambiguous geometry, checks each
  result against the request's literal words (see the "quote layout words literally" rule), and advises.
- Workers keep a session state file and hand off or compact on their own after a set number of edits or amount of
  context. They never lose track of which edits are done.
- No bake, found refresh, gate, landing or changelog until the user says "this pack is done". Then the coordinator
  runs one combined check, one found refresh, one bake if needed, one gate and one landing, with grouped ticket IDs.

## Acceptance

- One session ledger (a single file the user can read) lists every request in the pack: ID, room keys, the literal
  request, status (queued, in work, applied, needs the user, done) and the worker that has it.
- Edits are visible to the user while walking, without a bake, through the pack layer the game watches.
- Each edit has its own provenance and a per-ticket undo (`mapedit.py undo MAPEDIT.N`).
- A worker that compacts or restarts resumes from the ledger and state file alone, with no rediscovery.
- When the pack is closed: one gate, one landing and one changelog entry for the whole pack, plus a pack report
  (edits done, edits deferred, turns and tokens per edit, wall time).
- Measure: tokens and turns per edit compared with today's one-agent-per-edit flow (optimization row M).

## Validation

A dry pack of 5-8 real requests in one zone. Compare against the same requests handled one per agent: turns,
tokens, wall time and the user's corrections. Then `tools/quick_gate.sh` with the pack's focused smokes, once.

## Decisions and evidence

Settled with the user in a grilling, 2026-10-21 (rounds 1-6; terms in CONTEXT.md, "Map editing"):
- Terms: Map-edit session (one announced sitting), Edit pack (its requests, landed together; one pack = one
  session), Batch (one worker's share), Clash, Space, Portal, Instance, Miniature.
- Requests by chat or `mrequest`. Every request becomes a MAPEDIT ticket at once; Opus's questions and the user's
  answers live in the ticket, the ledger marks it "asked", chat carries a few at a time.
- A dedicated Opus map-edit session runs each pack and coordinates important edits and landings with the
  coordinator. Workers: Sonnet, at most 2, split by area; hand off after 6 edits (a starting value the pack report
  tunes) through the ledger.
- Anything may change, but sessions aim at small edits. Bugs and ideas the user mentions are filed at once as
  FIX/FEAT tickets in their place and listed under "Filed"; worked in the pack only when the user adds them.
- Ledger: `docs/tasks/mapedit-packs/<date>-<zone>/LEDGER.md` on the pack branch, one row per request.
- The pack has one branch and worktree; the user plays from it (`./run.sh` there). Layer edits go to one pack layer
  file the game opens as its edited layer (map-loader.json), seen about 1 s after a save; code edits after a
  restart; height edits after "bake now" (the only bake before the close). Pending heights are listed "needs
  bake"; an in-game marker waits until a real pack shows it is needed.
- Layers: the shipped hand layer `data/overlays/spaces.json` is renamed `layout_hand.json` (positions, sizes, hand
  spaces); hand heights stay in `heights_hand.json`. `data/world_overlay.json` is retired: its 23 rooms and 12
  spaces are shown to the user once to keep or drop, and the editor writes only to the pack layer.
- Close ("pack done"): no open Clash or lost hand place; fold the pack layer into the hand layers; one found
  refresh; a bake if any edit needs it; one gate; one landing with one changelog entry listing the ticket IDs; a
  pack report (done, deferred, turns and tokens per edit, wall time). The map-edit session lands its own pack
  through land.sh (AGENTS.md gets that exception when this is built).
- Announcement: `docs/tasks/mapedit-packs/ACTIVE.md` lists the frozen paths (data/overlays/**, layout and space
  code, bake); land.sh refuses other branches' landings there while it exists; HUD, parsing, connectivity
  work goes on.
- Editor features built before the first pack: FEAT.77 (developer mode), FEAT.78 (Clashes), FEAT.79 (lost hand
  places), FEAT.80 (mlift/mput), FEAT.81 (mstorey/mheight), FEAT.82 (help page and pointer review), FEAT.84
  (Portals, smerge/ssplit), all on the space model of FEAT.83 / ADR 0002.

Build order: FEAT.83 (design, adviser review, rebuild) -> FEAT.77-82, 84 -> K1 and this runner (ledger, pack layer,
worker loop, close, report) -> a first real pack measured against the one-agent-per-edit flow (optimization M).

## Process toolkit (2026-10-23)

Built before the editor-side runner, for the batches worked now (the user, 2026-10-23: a list of the instance entrances
and how they are formed, and a quick batch process, before the map-edit backlog):
- `tools/entrance_census.gd` + `.py`: every Portal of every space (1915 ways in, 1301 spaces on 395cab633) with both
  rooms (id, name, terrain, description), the exit (direction, door name, flags), the space's family and display, the
  look, model or icon and the piece EntranceModels picks, and why (anchor, rule, way, plain, hand evidence). `report`
  writes entrances.json/.md/.html: clue words of both rooms and 13 flags where look and words disagree; the page takes
  one mark per entry; `spec` turns marks into a place_by_hand spec (one hand line a mark; a space another spec wrote is
  listed for that spec).
- `tools/mapedit_batch.py run|remote`: drift, apply, check, space_dump (all four fixtures) and room_fingerprint against
  the base, arrows and ways in before and after, found status (refresh needed or not, never writes found.json),
  captures before and after (HEAD checked), one review.html; `--trial` reverts the layer.
- `tools/render_capture_set.sh`: `CAPTURE_VIEWS` picks views.
- Process: docs/agent-workflow.md, "Small map edits in batches".

## Handoff / resume

Updated: 2026-10-21 (Europe)
Commit: the task record and ADR 0002 only
Implemented: nothing yet; the design is settled (above).
Validation: none
Next action: FEAT.83's design pass.
Blockers / unverified: FEAT.83, K1.
Proposed TODO / changelog text: "Map-edit sessions: requests from a walk through a zone are batched to a few Sonnet
workers under one Opus coordinator; one landing per pack."
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; checked: the batch workflow (agent-workflow) and tools/mapedit_batch.py exist; the handoff is stale
