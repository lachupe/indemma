# ThinkPad work queue (coordinator, 2026-10-22)

The desktop coordinator's budget is nearly spent, so the ThinkPad takes these follow-ups, in order. Since 2026-10-22
the ThinkPad coordinates and lands itself (the user; tests on the desktop over `ssh arch`): write each job's line under
"Done" below (branch, SHA, gate line, anything left). One job per branch. M1 (docs/tasks/map-analysis/TASK.md) is lower priority than this queue.

## Rules

- **Tests run on the Arch desktop over `ssh arch`** (the user, 2026-10-23; ONE test session at a time may run on the
  ThinkPad when the desktop is fully occupied, with `--jobs=1`): every Godot run, test,
  import, capture and bake goes through `tools/remote_gate.sh BRANCH [tests|--auto]` or an `ssh arch` command in a
  desktop worktree; Python unit tests too when a gate is run. Otherwise the ThinkPad only edits, commits, pushes and lands
  (`tools/land.sh --no-tests` after a desktop gate). Every session brief says so.
  Traps: `tools/place_by_hand.py check|apply` start a headless Godot without saying so (run them on the desktop); a
  `git fetch` in a desktop checkout can collide with another and leave it on an old commit, so check `git rev-parse
  HEAD` before every capture or proof.
- Branch from origin/main; after every merge of main: `tools/store.sh pull`, `tools/store.sh check`, and
  `./run.sh --headless --import` before tests (stale data and missing imports caused most false failures on 10-22).
- `tools/worktree_setup.sh` before a worktree's first Godot run; everything through run.sh / tools/godot_slot.sh.
- Land with `tools/land.sh --session="coordinator: X" --gate` from a worktree (never the shared checkout); roll the
  CHANGELOG (`tools/changelog_roll.py`) after adding an entry. Never write data/world_overlay.json, never edit bake/ (mume-00, the mountain session
  on the desktop, owns it) or found.json (unless the job says so). Tests guard rules, not map state.
- Fix the source, not one call site; no forwarders; lower tests/architecture_allowlist.json where you remove violations.
- The proof for anything touching spaces or rooms: `tools/space_dump.gd --all/--nodes/--walker/--discovery --against`
  a dump taken on the base, and `tools/room_fingerprint.gd --against`, all 0 differences, unless the job changes the look.
- Before pushing: one `tools/quick_gate.sh` naming the tests near the change. A job that touches many files also runs
  `tests/run_all.sh --tier=all --no-cache` and reports the failures that are not on main as well.
- Bakes (the user, 2026-10-22): one release bake per batch of land fixes, not one per fix; refreeze the baseline
  (`bake/baseline.sh freeze`) only when a following step will actually run `baseline.sh check`.

## Hand-over from the desktop coordinator (state at adeda8ff5+)

- **feat88/leftovers** (3dc1220f0, FEAT.88 part 1; 261 files, forwarders and body reach-ins removed): NOT landed. Its
  full suite (`tests/run_all.sh --tier=all --no-cache`, desktop log storage/tmp/indemma-tests-<newest>/) failed
  ground_model_fixture (on main too), redhorn_pass (on main too, waits for the release bake), and three not yet
  compared with main: hud_smoke ("nothing else moves: the bottom window, its limits, the menu"), rectangles_smoke,
  overlay_keys_smoke (space keys: likely FEAT.83 steps 3-6, so maybe main). Run the same three on main; fix what
  feat88 broke (a caller of a removed forwarder that no test covered is the likely kind), then land it.
- **feat83/7-tests** (FEAT.83 step 7, a desktop Sonnet worker, still running at hand-over): when pushed, review and land.
- **FEAT.83 step 5** waits for mume-00 (the desktop's mountain session) to switch its bake readers to `portals[]`
  after its pits fix-3; it confirms in a message, then step 5 deletes the old shape (DESIGN.md step 5).
- **Release bake**: after mume-00's terrain/ledges-fix2 lands, run `bake/release.sh --run` (dry run first), then
  `bake/baseline.sh freeze` + `ref fast` + `ref full`, then the full suite on main. That release makes
  redhorn_pass green (fix-1's SKIRT). Per the bake rule above: the freeze only if a later step runs
  `baseline.sh check`, and fix-3 (pits) goes into the next batch's release, not a release of its own. Tell mume-00 when each is on main.
- mume-00 hands over: terrain/plains (ground textures, incl. the approved world_terrain.gd helper), fix-2, fix-3, the
  marsh fix (a read-only search is running; the cause comes before any src change), the ways-looks round (approved by
  the user). Its land clutter is parked; its record must get a new id (FEAT.90 is the animation lab's).
  mume-00 writes each hand-over into this file and the user says when; reread it then. Parked at mume-00 until the
  coordinator says go: plains textures (wait for the marsh result), bake round 4, ladders and climbs, its switch to
  the new entrance data, grass and flower models. Say go once fix-2 and fix-3 are handed over and the marsh report is in.
- tripo-rig-v3 has a commit after the landed part (7fc1bdb1c, Mixamo finger bones): another session's, land on handoff.

## Queue

1. **ground_model_fixture_smoke is red on main** (seen 2026-10-22 on 80f5bfce6). Find the commit that broke it
   (bisect on main since 2c24a0513), fix the cause, file a FIX record (`tools/task_index.py new --kind=fix`).
2. **FEAT.84** (`docs/tasks/backlog/features/FEAT.84.md`): smerge, ssplit and the markers, plus `sportal`/`sfront`
   and the Spaces panel's Portal list, on the schema-4 space model (docs/tasks/archive/space-model/DESIGN.md §2.9, §4;
   FEAT.83.md's step notes). The user's rule for any seed room: "If this member is only used once for initialization
   - ok. If it becomes reincarnation of the anchor under another name - not ok. This room should be possible to delete
   right after the space with it was created. Delete, remove, move - anything."
3. **FEAT.80** (`FEAT.80.md`): mlift / mput, `mput` beside a space's front Portal.
4. **FEAT.83 step 8** (DESIGN.md step 8), only after step 7 has landed on main: every way in drawn as a Portal, not
   one-way exits out ("Every way in, not one-ways out though"). This changes the look: make off-screen captures of 5-8
   spaces before and after into storage/tmp/feat83-step8/ for the user's visual check; no fingerprint identity needed.
5. **FEAT.88 leftovers** (FEAT.88.md, after the desktop lands feat88/leftovers): the 34 primitive builds that need new
   ShapeLibrary variants, the 15 MapExplorer forwarders (after step 7), and an architecture check that stops new
   one-line forwarders. Nothing drawn may change (fingerprints and dumps 0).

6. **Land terrain/ledges-pits** (mume-00, 2026-10-22; replaces terrain/ledges-fix2 and terrain/pits-fix3). The bake's
   ledges back in release.sh (two stages; --verify fails a bake that ships fewer ledges than planned; main ships 0) and
   the pits fix (unpit, gap_open, pits.fill before doors.hold; a lake's water and banks never filled; check_pits).
   Evidence: trial release (release.sh --run --out) exit 0, verify ok, 26 of 42 ledges shipped (16 left to ladders, too
   steep); map tier on the trial installed as data/world: 135 of 139. Reds: found_fresh (a trial skips the found
   refresh; the real release runs it), great_gates (16350 north 67.97 vs 68.02; passes on the shipped world, red on
   every trial since mountain round 3), sea_colour + waterfront (the Gulf of Lhun not sea: see item 8; main's code
   makes the same). Needs the release bake (one per batch). Not verified by eye: the square lake (captures in
   storage/tmp/ledges-pits/).
7. **Land terrain/plains** (mume-00): the ground shader and 12 ambientCG CC0 grounds. First `tools/store.sh push
   --only=ground` (the pictures are on the desktop's checkout of that branch), which records data/store.json; until then
   python_unittests' "data/store.json names every pack" is red (the gate's only red). Known: a straight-edged patch on
   a trail view, marsh and shore weak (docs/tasks/mountains/HANDOVER.md).
8. **The release bake loses sea** (found 2026-10-22, not caused by item 6): the shipped sea_mask.json was made by
   tools/sea_mask.py on 10-18 (917955 sea texels); every trial bake of main's code writes its own (917551), and the
   Gulf of Lhun rooms 104381, 104383, 110683 drop out: sea_colour_smoke and waterfront_smoke go red on the next release.
   Earlier trial suites missed it (they swapped only the heights). Owner: bake is mume-00's; file a FIX record.
   **The user, 2026-10-22: the terrain code (items 6, 7) lands now; the release bake waits for this fix, so the batch
   (ledges, pits, the sea mask) gets one bake.** Until then main ships 0 ledges and the 10-18 sea mask.

9. **Land docs/natural-separators (docs only)** (mume-00, 2026-10-23): the separator studies and FEAT.91 (20 work
   packages, docs/tasks/natural-separators/WORK-PACKAGES.md), the world-scale analysis FEAT.94
   (docs/tasks/archive/world-scale/), the agent-efficiency plan is a separate branch (docs/agent-efficiency). No code; the
   gate's json and task-index checks only. Not scheduled: the user starts FEAT.91 after the plains facelift.

## Done

- feat88/leftovers (FEAT.88 part 1): landed 79589924d (--no-tests; gate on 3dc1220f0 on the desktop 134 of 137,
  ground_model_fixture, redhorn_pass and session_live red on main too; hud_smoke was stale data). Left: queue item 5.
- feat83/7-tests (FEAT.83 step 7): landed 838001cf0 (--no-tests; gate on the merge e885ef517 on the desktop 49 of 50;
  overlay_keys_smoke red as on main: its checks read the schema-3 save shape, fixed next on fix/overlay-keys-schema4).
  Queue item 4 (step 8) may start. The desktop worker's locked worktree agent-ab4b66add5ec33e4c is left as it is.
- fix/overlay-keys-schema4 (FEAT.83 step 7's last piece): landed 017041868 (--no-tests; quick_gate overlay_keys_smoke
  4 of 4 on the desktop on the branch tip). Its CHANGELOG commit body has a garbled gate line; this line is the record.
- Queue item 1, ground_model_fixture_smoke (FIX.257): landed 16fd3bdf0. Bisect: db674881c (FEAT.83 step 4's minted
  space ids) moved only the input hashes; the ground digests are identical; refrozen. Gate 4 of 4 on the desktop.
- Queue item 2, FEAT.84 (feat84/editor): landed ac6d722bb (--no-tests; gate 12 of 12 on 1a1b20399 on the desktop; dumps
  and fingerprints 0 against ebc05d532). Left: a look in a live editor; moving or turning another way's Portal (after
  step 8). Queue item 3 (FEAT.80) may start.
- Queue item 3, FEAT.80 (feat80/mlift-mput): landed 70b5652f0 (--no-tests; gate 11 of 11 on 50afcb959 on the desktop;
  dumps and fingerprints 0 against 55df9cf93). Open for the user: what "beside the front Portal" means (built as: outside
  it, on its way's side). Left: a drop at the pointer; clashes wait for FEAT.78; not tried live.
- Agent efficiency G, A, B, F, H (db/agent-efficiency-gah): landed 97ac5d518; gated by its own tools/remote_gate.sh
  --auto on the merge (python 12 modules). From now on: gate a branch with `tools/remote_gate.sh BRANCH [tests|--auto]`,
  check a hand-over with `tools/handover_check.sh`. Not run for real yet: a trial bake through --auto, --record-main.
- remote_gate.sh takes a lock on the desktop test checkout (00a188ee4): one gate at a time, a second waits up to 2 h.
  Main's map tier recorded (`tools/remote_gate.sh --record-main`, main 00a188ee4): 137 of 140; red on main:
  redhorn_pass (waits for the release bake), found_fresh (waits for `found bake-input`, run with step 8's landing),
  body_scale (flaky under load, FIX.258; passes alone). Small bug seen: --record-main's line names main 21552769d while
  the record is 00a188ee4's.
- FEAT.78 (feat78/clashes): landed 118934e2e (--no-tests; remote_gate 13 of 13, handover_check ok on the desktop; dumps
  and fingerprints 0 against 00a188ee4). Not seen live: the red grid, the Squeeze button. The pack's open state waits for
  FEAT.76's runner.
- Layout batch (MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78; mapedit/batch-1023): landed a3024aeee after a remote_gate on
  its merge with FEAT.78 (hand_edits_hold and 6 layout tests 9 of 9; geo.gd clashes: none). New lines only for 78 (the
  Hillmen Village in place) and 50 (8172 one spot, shows after the found refresh); the other seven were already on main;
  all nine needs-verification. Bugs seen: place_by_hand.py check crashes on float `watch` ids; re-applying mapedit50
  refuses space:a-steep-slope (`into`).
- Step 8 (feat83/8-every-way cca35576b, the waymark): gate 263 of 264 (the red red on main too), fingerprint only
  Portals; its captures wait for a reboot of the desktop (NVIDIA driver and library mismatch: Godot renders in software),
  the user's call. Then the user's look, then land with `found bake-input` (it also makes found_fresh and MAPEDIT.50 green).

2026-10-23 (the coordinator): sessions started on the user's word: noc-verify (headless check of MAPEDIT.35/36/45/52/53/55/75,
report only), feat83-legacy (step 5a: old space ids retired, bake compatibility kept), feat83-display (step 9's
"2-3 rooms in a cell" rule behind a switch, captures for the user), pbh-fixes (place_by_hand.py: check crash, mapedit50
re-apply, spec drift). All land after step 8; found.json stays the coordinator's. After step 8: FEAT.84's other-way
Portal moves and FEAT.80's pointer drop with FEAT.78's clashes.

2026-10-23 (the coordinator): FEAT.83 step 8 landed (035e599d2, the user approved the captures) and found.json refreshed
with `found bake-input` (d24c24851: 952 spaces hold 9607 rooms, 7 positions and 219 spaces changed). On main:
found_fresh, portal_read, space_portals, hand_edits_hold, mapedit_request pass. For mume-00: `bake.spaces` now has a
drawn Portal for every way in (look door/stairwell/model where it was none); the next world bake reads this found.json.
Still red on main: redhorn_pass (the release bake). The flaky mapedit_request crash under a full gate is filed (see TODO).

2026-10-23 (the coordinator): landed FEAT.83 step 5a (38e19c791; found.json 4bd89cdf3, 59 parent renames), FEAT.92 (step 9,
13fd2ae31, switch off; the user: 1-3 rooms become miniatures; nested places pending), place_by_hand.py fixes (7954b3fec).
found_fresh green on main. For mume-00: step 5 proper (dropping `anchor`, `stands`, `entrances[]` from `bake.spaces`)
now waits only for its readers' switch to `portals[]`/`front`; order_key/`was` stays until then.

## Go for mume-00 (the coordinator, 2026-10-23, on the user's word)

Main is at 483f75cea or later. Since your last hand-over, main changed what the bake reads:
- FEAT.83 step 8 (035e599d2): every way into a space is a drawn Portal; `bake.spaces` `portals[]` gains door, stairwell
  and model looks where it was none (332 spaces). Step 5a (38e19c791): the old space ids are gone on our side; `anchor`,
  `stands` and `entrances[]` are still in `bake.spaces` for you.
- FEAT.92 (step 9) is landed with its display switch OFF. Its hand round (08b43e356) adds 13 hand spaces (two zones as
  one instance each, seven `display` lines) and a cave-rock shader (rock_mass.gdshader) in src only.
- found.json refreshed three times today (latest e209e69f3); found_fresh is green. The coordinator stays its writer.

In this order, a branch and a hand-over in this file for each, as before (no main pushes, no found.json):
1. **FIX.260, the sea mask** (docs/tasks/backlog/fixes/FIX.260.md): a fresh bake must keep the Gulf of Lhun's sea
   (104381, 104383, 110683; sea_colour_smoke and waterfront_smoke green on a trial release). When it is handed over, the
   coordinator lands it and runs the ONE release bake for the batch (ledges, pits, sea mask; dry run first). That also
   turns redhorn_pass green.
2. **FEAT.83 step 5, your side:** move the bake readers of DESIGN §1.4 to `portals[]`/`front`, and
   `room_heights.left_out_rooms` to the members in the bake answer; then confirm, so the coordinator can drop the
   compatibility fields.
3. Then the parked list, one at a time: the marsh result first, then plains textures (the trail view's straight patch,
   marsh and shore); bake round 4; ladders and climbs (the 16 ledges too steep for the release); the switch to the new
   entrance data; grass and flower models (land clutter under a new record id, FEAT.90 is taken).
Each that changes the world waits for the next batch's single release bake.

2026-10-23 (bake-takeover, a ThinkPad session on the user's word): took over mume-00's go items 1 and 2 and owns
`bake/` for them (mume-00 does not edit it meanwhile); item 3 (the parked list) waits for the user. This line was
meant as a main commit of its own; a permission check refused the push, so it rides on this branch.
- **Go item 1, FIX.260** (fix/260-gulf-sea, see FIX.260.md): cause 12536ff73 (10-20): the planes stage kept its tiles off
  the sea through the sea_mask.bin an earlier bake left in the output folder; a trial's new folder had none, and the tiles
  drew river across the gulf. Fix: the stage makes the mask from this bake's own classes before the tiles. Trial release
  of 44ade69e1 on the desktop (storage/tmp/fix260/): exit 0, verify ok, sea mask 917955 texels (the shipped count, none
  lost), 28 of 44 ledges shipped (16 to ladders). Trial installed as data/world: quick_gate sea_colour, waterfront,
  redhorn_pass 5 of 5; python 2 reds only a trial has (store record, readings_sides), the release clears them. Ready to
  land; then the batch's one release bake (dry run first).
- **Go item 2, FEAT.83 step 5 bake side** (feat83/5-bake-readers 535dc718, NOT ready to land): the bake reads `front`
  and `portals[]` only; left_out_rooms() gone (members of the bake answer). surface_entrances() byte-identical (1321).
  B0 (inputs-e04fe9f8, refs fast+full on main): check fast and full DIFFER (land, corridors, paint). Cause proven: 18
  spaces have an `anchor` that is a world room but no front Portal (`front` ""; e.g. space:a-steep-slope 8181,
  space:a-lonely-hill 7268, space:the-tunnel-under-trail-end 123122); with `front` falling back to `anchor` the check
  equals the reference. Decision needed before the compatibility fields can go: give those 18 a front room in the bake
  answer (found tool), or accept the change in the next release.

## Focus from 2026-10-23 (the user)

"The spaces change originally did not imply that any of the instance entrances have to change right now ... We need a
way to do mapedits, also to fix the instance entrances or at least gather a proper list of them ... get the whole
mapedit package done - tools processual part and spaces." And: "we also need to get all the mess fixed, that unraveled
due to mountains changes. ... I do not mean to get the existing MAPEDIT tickets all done, this can wait - we need to get
the toolkit for map editing done."
- editor-kit: FEAT.79, 81, the FEAT.80 pointer drop, FEAT.84 other-way Portal moves, FEAT.77, FEAT.82, one at a time.
- mapedit-tools: the entrance census (every Portal, its look, why, both rooms' clue words, flags) and the batch tool
  (drift, apply, dumps, arrows, found dry run, captures, one review page); FEAT.76; the workflow doc.
- bake-go: a census of the regressions from the mountain work, a FIX each, then fixes one at a time (marsh first).
- bake-go after FIX.262 and FEAT.93 (the user, 2026-10-23): the spikier mountains by the trails (bake round 4), then the
  ways variety (WAYS-VARIETY.md; "Zigzag was supposed to be walkable"), mountains HANDOVER.md "Open" 3 and 4.
- On hold: the MAPEDIT backlog (18 open, about 74 to verify), FEAT.92's switch (off), FEAT.83 step 5's 18 spaces.
- Waiting for the user's yes: FIX.261 (door gaps, fix/door-gaps 47e8194ed). MAPEDIT.90 is handed over as it stands.

2026-10-23 (bake-takeover, hand-overs for the coordinator):
- **FIX.262 item 5, A Gory Cave** (fix/262-cave-foot 9cf3dfcd8, client): ModelFooting seats a model where its outside room is drawn
  in the world. remote_gate 6 of 6. Ready to land (no bake).
- **FIX.262 item 4, great_gates** (fix/262-gates-set-in dc94dcedb, bake): bake/set_in.py holds the hand's set_in on the final
  land. Trial: great_gates and 7 more green; captures storage/tmp/gates/cmp2-*.jpg. Waits for the user's look (taller slot sides, a
  straight-sided block west of the stair), then the batch's release.
- **Storey statements** (fix/bake-storey-statements 8f2fe19a3, bake): story.py reads `mstorey N` statements; unit tests 71 OK. Lands
  with the next release batch.
- **FEAT.93 maze mist** (feat/93-maze-mist f2204a674, client): fainter (0.32), wandering 2.1, patchy; remote_gate 8 of 8; captures
  storage/tmp/mist/cmp-*.jpg. Ready to land.
- **FEAT.93 marsh water** (feat/93-marsh, bake + client): marsh rooms by their words, each its water share from its description
  (listed in water.json `marsh`), water in patches smaller than a room, shallow green, no falls; a lone pond in a marsh a pool.
  python 29 OK; quick_gate 9 of 9. Trials 4-8 on the desktop (storage/tmp/marsh93/ba<N>-*.jpg). Lands with the next release
  bake. Open: broad flat green spots in close views, suspected the ground shader's own marsh pools (FEAT.93 record).
- **FIX.263 + FIX.264 mountain banks and faces** (fix/263-264-mountain-banks fc74f1300, bake + client): a mountain river's banks
  rise from its water (no trench at 8187), in mountain country only; steep faces read as rock (live in the land bake, no room or
  river colour on sheer faces, rock by the drawn facing). Gate: Godot 15 of 15, python reds as main; trial 3 tests green with its
  world installed; captures storage/tmp/fix263/t3-*.jpg. Lands with the next release bake.
- **FEAT.95 trail spires** (feat/95-trail-spires 3275effff, bake): rock pinnacles 40-80 units with ledges and broken faces, 1-4 cells
  off every trail, lowest nearest it; the user: "Yes, this look". Gate: python 38 OK, trial map tier 135 of 139 (reds explained in
  the record; height_invariants and seat_vertical pass with the trial installed). Sheets storage/tmp/spires95/f-*.jpg. Lands with the
  next release bake.
- **FEAT.103 ways looks** (feat/ways-variety c7080e895, client only): a look under each way's piece (handholds, clefts, scrambles,
  ropes, iron rungs, cut or boulder steps) by the words and a seed per pair; timber ladders from about 87 % to 1 % of the ways over
  the ground, no area over 50 % for one look. Gate 137 of 137 (record), way_looks_smoke. Captures storage/tmp/ways102/z-*.jpg.
  Waits for the user's look; no bake.
