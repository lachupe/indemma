---
id: "FEAT.414"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.414 — mumesync: a C++ position sync library for the built-in core (Pandora's candidates and passes, MMapper's exit checks and server id)
## Goal and scope

The built-in MMapper core (ADR 0170, 0172) has no map and no position syncing; rooms are keyed by MUME's server id (ADR
0169). MUME gives no id when the player sees nothing (dark, blind, fog) and in rooms without a number, so with the
built-in core the body stops in the last lit room. Build **mumesync**: a small position sync library that takes the best
of the old Pandora mapper and of MMapper's path machine. It is used only with the built-in core; a separate patched
MMapper keeps its own path machine (FEAT.415).

Study and sources: indemma-knowledge `proposals/position-sync-2026-11-29/README.md` (branch study/position-sync, then
main): how each tracker works, MUME's facts in the dark, edge cases. Pandora: github.com/MUME/PandoraMapper. MMapper's
path machine: MMapper `src/pathmachine/`, `src/map/` comparisons.

### The user's requirements (2026-11-29)
- "we need best from both worlds."
- From Pandora: approximate string matching with set limits (name, description); a fast name/description index (its
  ATree, which "may be replaced by a hashmap of sort"); its passes: "each new evidence reduced or resetted the candidates
  round. This was flexible for the situations when some of the evidence was disappearing due to effects. Blindness,
  exits etc". Pandora "worked much much better in the dark, blind, no light situations and in situations AFTER sudden
  movement across the map - portal, teleport, summon or just totally unknown move. It also recovered better."
- From MMapper: its exit checks (with the tolerated differences: secret doors, roads, door flags), reverse exits, server
  id support, its useful workarounds. "we do NOT need experiments, mapping etc."
- Prespam prediction: both mappers matched "movement failed" against stored messages; the core already parses MUME's
  refusals (`MMapper.Char.Refused`), so the library keeps the queue of steps sent ahead and drops the head on a refusal.
- "C++ syncing lib … data structures independent, to make it possible to integrate in mmapper later."

### Design (proposal, the coordinator's of 2026-11-29; confirm with the user where marked)
- **Language and home:** plain C++17, no Qt, its own library target in the MMapper core checkout (`exp/core-backend`,
  e.g. `src/sync/`) or its own small repo; built into the `MumeCore` GDExtension (native/mume_core) and into the
  standalone `mmapper-core`.
- **Map through an interface the host implements** (`MapView`: room count, room(i) -> name, description, terrain,
  server id, exits by direction -> targets + door/flags; byServerId). The library builds its own indexes once: server
  id hash, normalized-description hash, approximate name/description index (trigram or BK-tree). Indemma passes its
  baked map once at start; MMapper later needs only a ~100-line adapter from its World.
- **Events in** (all produced by the core already): room seen (name, desc, terrain, exits, server id if any, light/blind
  /fog state from the prompt), move confirmed (`Event.Moved` dir), move refused (`Char.Refused`), look, resets (death,
  recall, void, reconnect, map reload).
- **Out:** `{room, how: confirmed | tracked | searching | lost, candidates[]}`, published in `MMapper.Map.Position` (new
  fields) by the built-in core; the client places the body from it.
- **Algorithm:** a server id is decisive and resets everything. Otherwise Pandora's candidate set and passes: each event
  is evidence; evidence present filters the candidates (approximate match within limits; exits compared the MMapper way);
  evidence missing (blind: no name/desc; dark: no exits) does not filter; a move advances every candidate through its
  exit in MUME's direction. When the set empties, a new round starts from the current evidence (search the index:
  Pandora's recovery after portal/teleport/summon/unknown move). A jump is accepted only when the candidates narrow to
  one and the following room agrees.
- **Showing the position (proposal for the user):** no invented probabilities. Rank candidates by how much evidence
  they matched in this round. One candidate, or all candidates the same room: show it (tracked). Several: show the
  body at the last confirmed or tracked room as uncertain (spirit) and, optionally, faint markers on up to 5
  candidates; never jump the body to a guess. Repeated flees in the dark do not multiply candidates by themselves (MUME
  sends the flee direction in Event.Moved); they multiply only where an exit has several targets or the direction is
  unknown.
- **Lasting records** (visits, profile, corpse route) take only rooms MUME named (confirmed).

## Acceptance

- mumesync builds without Qt; unit tests in C++ with a small in-memory MapView.
- Strip-id replay: recorded and generated walks with ids removed for k steps never publish a wrong room; dark walks,
  blindness, fog, doors (secret/closed), refused steps with steps sent ahead, repeated flees, branching exits, recall,
  teleport/portal/summon recovery, death and reconnect.
- Wired into the built-in core and the GDExtension; with the built-in link the body follows in the dark and recovers
  after a teleport; with a separate MMapper nothing changes.
- An ADR for the sync rules (next free number at landing).

## Validation

MMapper-core ctest (new mumesync tests); Indemma `tools/quick_gate.sh` with a smoke that drives the built-in link with
id-stripped recorded bytes. A live recording (dark room, blind, recall/teleport) only with the user's OK, said to the
laptop's agent directly.

## Decisions and evidence

The user's words above (2026-11-29, the core-extraction session). Open for the user: the display rule above; the
candidate cap; whether a live recording may be made.

## Handoff / resume

Updated: 2026-11-29 Europe/Berlin
Commit: Indemma `feat/l-sync-414` (step 3), cut from `feat/l-sync` (FEAT.415); the MMapper core merges feat/l-sync-core (steps 1-2 and the exit-direction fix).
MMapper: https://github.com/lachupe/MMapper.git exp/core-backend c99ad270
Implemented: step 1 mumesync (MMapper `src/sync/`, Qt-free, TestMumeSync); step 2 the core's glue
(`FrontendSync`, `MumeCore::loadSyncMap`, `MMapper.Map.Position.sync`); step 3 in Indemma: `SyncMap` writes the game's
map (user://sync/, once per map file, on a worker), `MumeCore.load_sync_map()` bound, `CoreTransport.use_map()` loads it
after each map load (built-in core only), `MapMatch.place()` and `BodyView.body_how` place the body (confirmed and
tracked solid, guess as a spirit at the best room, searching stays); lasting records only from confirmed rooms. ADR 0176;
spec line in docs/specs/mmapper_frontend_protocol_spec.md.
Validation: tests/position_sync_smoke.gd (generated map and walk, ids stripped, through the real core); MMapper ctest
TestFrontend, TestMumeSync.
Next action: land with FEAT.415 (Indemma `feat/l-sync-414` contains it) and MMapper `feat/l-sync-core` into
`exp/core-backend`. Follow-up: the core never calls `FrontendSync::onStepSent()` (steps sent ahead are not queued yet).
Blockers / unverified: what MUME sends in the dark is inferred from MMapper's code, not seen on the wire (no live
recording, the user's decision); not tried on the whole map in a running game.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
