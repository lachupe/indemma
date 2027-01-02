---
id: "FEAT.136"
kind: "feature"
status: "open"
priority: "P2"
area: "review/performance"
legacy_id: "FEAT.136"
owner: "unassigned"
---

# FEAT.136 — Review 2026-10-28, performance: 30 ticket drafts to split and run (PERF.1-30)
## Goal and scope

The review day of 2026-10-28 (the user: "I want to run full code, architecture, rendering, tests, agentic coding
review"; "make sure you have all your findings either in one ticket for later separation and execution or already
split tickets"). This ticket holds every performance finding of that review for later separation: 30 drafts, each
a full ticket body (source to remove, places, fix as one API or one path, contract test, effort, the ticket it
extends) in `indemma-knowledge/proposals/review-2026-10-28/performance/tickets.md`, ranked and argued in `report.md` beside
it (indemma-knowledge commit 7fb3d35). Every draft was found by a slice reviewer and checked by a separate refuter on
main 1eba25d69; the report's section "What the refuters corrected" says where a draft was narrowed.

The drafts, in the report's order (draft names, not ids: a draft becomes a FIX or FEAT with a new id when split):

- PERF.1 — LandBake re-bakes only the chunks a change touches, with one plane per level and uniforms copied on change
- PERF.2 — The discovery cascade off the main thread: configure() work, country and rock rasters by dirty rect, no height re-upload
- PERF.3 — One model-loading API for every kit, prop, weapon, container, herb and portal model; KitWarmer reads its table
- PERF.4 — One compiled word-pattern table, read-only after warm-up; every per-call RegEx compile deleted
- PERF.5 — A shared side is built once, by the room update_owners says shows it
- PERF.6 — MapOverlay.resolve() hands out one frozen patch; beside(id, side) memoised; field() without allocation
- PERF.7 — MapWindow revision counters replace eleven hand-rolled stale() keys in the world followers
- PERF.8 — HUD widgets refresh on ActionModel.changed and session signals, not every frame; the room card fits its text once
- PERF.9 — The main thread never waits on a worker in play: the hand-pollers onto JobQueue, build_level always spread, the mask base deferred, RockMass on a job
- PERF.10 — One FrameBudget: every slicer takes its deadline from take(owner, priority); noted scopes charged; one thread clock
- PERF.11 — Every file write or read in play goes through IoQueue or a cached reader, with a lint
- PERF.12 — The link parses each chunk once: a TerminalChunk for subscribers, no parse for unread subscriptions, no re-stringify, no JSON round-trip comparisons
- PERF.13 — Shader rules as a lint, one noise.gdshaderinc, water noise gated by its weight
- PERF.14 — Figures: the shared library baked offline, one builder, a visibility and distance tier
- PERF.15 — MaterialLibrary split into typed registries with O(1) counts; one "kind seen" registry read by ShaderWarmup
- PERF.16 — Labels at constant screen size through one ScreenScale updater; one copy of the formula
- PERF.17 — perf_probe measures the game's own paths: LayoutPipeline.load(), and a session feed with contents, figures and weapons
- PERF.18 — One screen-pick service with frustum rejection for the hover tooltip, the editor and loot
- PERF.19 — The link's frame size is a contract: one constant set on the socket, enforced by MMapper's sender, and Room.Known dropped until something reads it
- PERF.20 — One start-up schedule: the loader starts first in _ready(), its result is taken up as soon as it returns under the hold that exists, and only the view's release waits
- PERF.21 — finish_load()'s data work goes to the loader: rekey, Discovery's configure on a knowledge snapshot, count_found, the vertical seating in Discovery mode too, and the overlay's hash replaced by its revision
- PERF.22 — One persisted layout snapshot keyed by every input, read in place of the stages; the overlay's layers parsed on the pool and merged once
- PERF.23 — The shader caches on a cold laptop: the raised pipeline-cache chunk is kept after settle, and the Shader Baker is tried for the release export
- PERF.24 — Indexes are maintained as rooms come and go, never rebuilt whole: one 16-unit RoomGrid for the ground lookups, and the fingerprint index built at load
- PERF.25 — The band's prelude and flush off the main thread: the beyond lattice, joins and line from one ground sampler the worker reads, batches returned keyed and packed, strips with normals
- PERF.26 — The plans' kit table is filled from the body's own list before rooms build; a miss is a contract failure, not a retry
- PERF.27 — Static caches bounded and registered: MaterialLibrary's scans and sweep gone, RockMass keyed by its inputs' versions, one material key, every static cache in the ledger
- PERF.28 — Views refresh at most once a frame: the link's deltas apply to the state at once and the HUD reads a coalesced `changed`
- PERF.29 — The numbers this round lacks: a soak mode, the native band split, a laptop start-up timeline, Room.Known's size
- PERF.30 — MMapper does no work for a frontend nobody has: one gate before a message is built, structured replay state, panels paused with the canvas

## Acceptance

- Each draft is split into its own FIX/FEAT (keeping the draft name in the title), merged into an existing ticket it
  extends, or closed here with a reason.
- This ticket is done when no draft is left unsplit.

## Validation

None of its own: each split ticket carries its own.

## Decisions and evidence

- First to split: PERF.1 (the land re-bakes all 108 chunks on every discovery), PERF.9, PERF.10, and the gaps round's memory item (the 1.5 GiB low-water mark on 8 GB; lossless textures in VRAM done as FEAT.148, on main 2026-10-29).
- Map of the code all reviews read first: `indemma-knowledge/proposals/review-2026-10-28/map/MAP.md`. Its D2 ("ten-plus
  ground-height functions") overstates: checked 2026-10-28, `GroundHeight` is the one API (212 calls in 70 files);
  what is left is ARCH.13.

- 2026-10-28: the memory-first PERF spec (`mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md`)
  is filed as FEAT.148 (M1, model textures VRAM-compressed; done, on main 2026-10-29), FEAT.149 (M2, room budget and its low-water mark), FEAT.150
  (S1, LandBake re-bakes only what a change touches; PERF.1 narrowed) and FIX.311 (L1, the link's largest frame;
  PERF.19, Indemma side). Order: L1 and M2, then M1, then S1.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: dirty (this file)
Implemented: nothing; umbrella only
Validation: none
Next action: split the first items named above
Blockers / unverified: none
Proposed TODO / changelog text: none
Merged in 2026-10-29: FEAT.68 (PERF.14/25 context; b01eda0fd carries FEAT.63's id by a slip)

Cleanup 2026-12-01: left open. Its drafts were never filed as separate records (the draft names TEST.n, AGT.n and PERF.n are not record IDs; the PERF.n records in docs/tasks/backlog/perf are other tickets that reuse those numbers, PERF.1 being the load test tour), so there is no list to supersede it by. Split the drafts into FIX/FEAT records, or close this record by a decision.

## Triage against main, 2027-01-02

Each draft checked against main c625f2ff3c by a reader (searches and file headers, confidence marked per row): 9 done, 3 stale, 8 held by open tickets, 6 still true (PERF.21, 15 with 27, 26, 18, 29), 4 unsure (PERF.13, 14, 20, 25). Table with evidence and the list of what is still worth filing: <storage>/topics/reviews-0102/old-drafts-triage.md. No ticket filed from it yet; the unsure ones are settled before this umbrella closes.
