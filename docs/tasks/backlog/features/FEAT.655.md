---
id: "FEAT.655"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.655 — Whole world as baked chunks, side tiles first: posed in the bake per 64-unit tile with change detection, all in RAM, a ring handed to the renderer
## Goal and scope

Request (the user, 2026-12-17, in order): "I'd say we build all rooms and keep them, fully. I'd even say we do that live,
allowing the user to log in before it is finished. We keep filling the buffer on a side-thread. We start in the room where
the user logs in and keep drawing. But preferably the user waits until we are fully ready." / "Refine handling of the secret
exits and moving doors - this should be a door problem really?" / "And implement" / "Refine loading this ready tiles on
demand. I.e. keep them in memory, but swap in for rendering in advance" / "Actually the GPU can borrow up to 32Gb, so this is
not true about 3Gb. Lets ignore the video ram limit for now" / "Implement it in the simpliest way, but without breaking any
bake rules - per-edit should be possible and cheap! change detection, no unnecessary fan out etc".
Outcome: the world's static geometry is baked per 64-unit chunk (frame, storey, x, y), every chunk held in RAM, a ring round
and ahead of the player handed to the renderer. First family: the side tiles (SideDraw's runtime posing). Exclusions:
room tiles' runtime draw (ground, trees, props: already baked per tile by 8t), cave shells (PERF.97), far way fills (design
section 6, its own step).
Depends on: design `<storage>/advice-2026-12-17/build-whole-world.md` sections 6, 7 and the user correction; probe
poc/world-chunks-1217 @ ea7370e837 (`<storage>/world-chunks-1217/notes.md`, verdict GO).
Constraints: ADR 0328 (Python transformers, pieces in the store, binary exporters at the end), ADR 0239 (an edit builds only
what it reaches), ADR 0140 (workers do not bake), ADR 0266, the architecture split (bake never references src/runtime);
ADR 0415 (this ticket's design, proposed).

Fact and owner: new: side chunk rows (owner step 8c, bake/side_chunks/); the drawn side pieces stay SideDraw's.

## Acceptance

- A one-room edit on a scratch copy of the piece store re-computes only the side chunks whose stamps it moved (its own
  tile and, where its pieces cross, the neighbours'); an unchanged replay computes and writes nothing.
- Pictures equal to today's at rooms 117089 (Bree) and 6321 (forest), off screen, same camera (probe noise level:
  under 0.2 % of pixels over 8/255).
- Handing a chunk to the renderer costs under 2 ms on the main thread (p90 and worst reported), charged by bytes and time.
- On a relocation no chunk of the arrival ring is shown late: the view waits for the ring, never for posing.
- A secret find and a room seen change no baked tile and start no re-pose: only the edge mask.
- SideDraw's posing, model-fact learning and tile jobs are gone; no second path draws side pieces.

## Validation

- Python: tests for the 8c producer (stamps, the one-room edit, unchanged replay) and the 8ce exporter's index.
- Godot: side_draw_smoke, side_dial_smoke, earth_bank_smoke, variance_smoke, forest_filler_smoke rewritten on chunk data.
- Visual: Capture rooms: 117089 6321.
- Measurement: upload ms a chunk and relocation ring from the perf tour.

## Decisions and evidence

- 2026-12-17 (worker): the brief assumed the bake could run the game's side posing as the probe did. It cannot: the bake may
  not reference src/runtime (architecture `split_edge`, enforced), ADR 0328 moves the bake to Python, and the posing reads
  model facts (fit, foot, palette check, tree heights per kit) from loaded meshes through about twenty runtime classes; the
  dial value (`SideDial.custom_of()`) depends on the posed height. Hence ADR 0415: Python step 8c decides model-free rows per
  tile (place, turn, size, colour, edge, variant, tree kind per kit, land under it, across direction, distance to the nearest
  opening, bank arrays and kit groups per edge); the game turns rows into ready buffers with model facts on worker threads
  during Loading. Board: no Bake reshaping session exists; the coordinator's view (f64a5e8bdb20): a separate step with its
  own stamps, checked against ADR 0140 and ADR 0328, recorded in an ADR.
- Plan in two worker jobs, one problem each (AGENTS principle 4):
  A. Bake: `bake/side_chunks/` (8c producer, 8ce exporter), recipe and folders rows, a Python port of the record decode,
     lines/across/nearest opening, bank arrays (BankMesh.arrays_of, value noise) and kit unpack; per-tile stamps; Python
     tests; proof on a scratch store copy: whole map, a one-room edit, an unchanged replay. Est. 1-1.5 days.
  B. Game: `SideChunks` reader and RAM fill (workers, nearest the login room first, model facts applied there), SideDraw's
     ring built from ready buffers (bytes and time a frame), edge masks for knowledge, posing and jobs deleted; the five
     smokes moved to chunk data; chunk materials in the shader warm-up; pictures 117089 and 6321; upload and relocation
     numbers. Est. 1.5-2 days. Needs A's file (from the scratch proof) for its pictures.
- Pictures equal need the Python port to match GDScript floats (banks' value noise, across fit); A proves it by comparing its
  rows with SideDraw's on the two windows before B starts.

## Handoff / resume

Updated: 2026-12-17 Europe
Commit: see branch feat/world-chunks-1217
Implemented: ticket, ADR 0415 (proposed). No code yet.
Validation: none yet.
Next action: worker A (bake producer and exporter, scratch proof).
Blockers / unverified: ADR 0415 awaits the Bake reshaping owner or the user.
