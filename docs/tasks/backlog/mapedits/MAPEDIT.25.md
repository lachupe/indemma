---
id: "MAPEDIT.25"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.25"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "319-328"
closed: "2026-10-29"
---

# MAPEDIT.25 The Falls of the Glanduin: In the Rushing Torrent as an instance behind a falling waterfall

## Current triage

Falls hand instance/opening implemented; curtain/opening darkness explicitly unseen.

Evidence: ["TODO.md:319", "CHANGELOG.md:620 2026-10-10"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 319–328

- **MAPEDIT.25 The Falls of the Glanduin: In the Rushing Torrent as an instance behind a falling waterfall** *the user,
  2026-10-10: "Make 119476 and room E U an instance, hidden behind the actual waterfall, which is actually falling. You
  can add some hint, that there is something to the east, but otherwise 12353 and 12354 should look like a normal
  waterfall falling into 12353. To the east there might be some dark opening behind the waterfall, nothing else. No
  rendering of the outside rooms. Make it a manual adjustment if needed, remember it."* The rule S-2 ("displaced") made
  patch:mume:14119973 (In the Rushing Torrent 119476, In an Underground Spring 119477, A Subterranean Alcove 119478 in
  its nested cave) a miniature drawn on the east side of At the Bottom of the Falls (12353); and no fall was drawn, the
  readings giving 12353 and 12354 a fall between storeys their up and down exits do not stack.
  **Done 2026-10-10 by hand (branch falls-hand-fixes)**: spaces.json and readings.json entries, tests/falls_hand_smoke.gd; history in docs/history/todo-done-2026-10.md.
  Unseen (nothing rendered): the curtain, the opening's size and darkness.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.25.
Pictures: MAPEDIT.25-12353-eyes, -12353-play, -12353-low, -12353-wide, -12354-play.
Reading: partly. A curtain of water falls from a rock lip with a dark hollow behind it, and nothing of the instance is drawn outside. Looks wrong: the fall is low, a dark rock arch over the river with the water above and below nearly level, so it does not read as a waterfall from a height ("which is actually falling"); a rock pillar with the climb's ladder stands in the middle of the curtain; the curtain's top ends in a blurred straight band against the sky. Heights and the curtain are code (Waterfalls) and the bake, not a data edit.
State: needs-verification (the user decides whether the low fall is acceptable). No edit; undo: none.

### 2026-10-16 bake-mapedits, round 2 (the user's answers of 2026-10-15; same branch, one combined bake)

After merging main (aaccd26c4) into the branch; the bake into data/world and tools/found_refresh.sh as the integrator's delegate (restamp: the same land). Pictures off-screen (xvfb-run, Forward+, shipped layers) in /home/aza/mume/captures-2026-10-15/bake/.

Asked with this bake (the coordinator, 2026-10-15): the river above the Falls of the Glanduin about 9 over the
pool ("some thirty feet"; about 3 now). Not done: it needs more than the bake. The fall is a way up and down between
12354 and 12353 (CLIMB, FLOW), which the bake leaves to the client as a raised pair, and the river's own falls are
capped at a walked step in the channel's profile; a 9-unit fall wants the falls step in the bake (Y.15, new bake code).
Recorded, left for that scope.

### 2026-10-15 code-mapedits (batch code-mapedits: MAPEDIT.13, 25, 26; branch worktree-agent-a6bb10c2b0f258f05)

Change, two of the three faults:
- The climb's pillar out of the curtain: hand `place` in data/overlays/spaces.json, mume:14119973 (12353) `exit:up` at [7.3, 6.6] and mume:4061045 (12354) `exit:down` at [-7.3, 6.6]: the north end of the side they share, against it (the border rule's own 7.3 in), at one place of the side, clear of the curtain (its half width at most 4.9 at its foot; the pillar's half width 1.1). It stands on the north bank, by the Road of the Smiths (12145) the climb serves. Not hidden: the climb is the only way up.
- The curtain's top: src/runtime/world/waterfalls.gd. A curtain falling clear of the rock (`behind`: "opening") lies over the top's water for FLAT_RUN 0.4 at most, no longer the profile's whole run (about 3.6 of sheet lay flat on 12354's river, seen from the pool as a straight band); every fall's lip and the row under it wander in and out over the edge (LIP_WANDER), and the fade in over the lip begins later at some columns and towards the sheet's ends (LIP_TEAR, through the sheet's UV; the shader is unchanged).
Not changed (the bake's): the fall's height. The words say "a large drop of some thirty feet" (about 9 units); drawn 3.0 (12354 at 5.05, raised 3.15 by MapElevation's solve, over 12353 at 2.04). The cascade already stands 2.7 over its upstream river (12359 at 2.36, 12360 at 2.46): raising it more by hand makes the river climb to the lip; lowering the pool puts it under its outflow (12355 at 1.79). For the land's bake: the Glanduin above the falls (12354, 12359, 12360 and on, with their valley) about 9 over the pool 12353, upstream >= lip >= pool + 9; or the reach below (12353, 12355 and on) sunk about 6 with 12354 kept. waterfalls.gd measures the drawn ground, so a rebake needs no code.
Adviser (opus): move the climb, do not hide it; the height is the bake's.
Pictures (off screen, xvfb, Forward+ on the RTX 3060 Ti, noon, the user's overlay as committed) in /home/aza/mume/captures-2026-10-15/code/, each `-before`/`-after`: MAPEDIT.25-12353-eyes (the curtain's top a clean curve, the pillar on the north bank), -12353-climb (new view, orbit 30 0.15 18), -12353-low, -12353-play, -12353-wide, -12354-play. The before pictures are the eye-mapedits ones (same code); -12353-climb-before taken with the changed files set back.
Reading: no pillar in the curtain, and its top is the sheet's curve against the sky, not a band; the climb's rock stands on the north bank, its top at the cascade's rim. Still low: the water above and below nearly level (the bake, above).
Checks: falls_hand_smoke glanduin() (the climb by hand beside the curtain, at one place of the side; the curtain lies at most FLAT_RUN over the top's water and its lip wanders), waterfalls_smoke.
Undo: drop the two spaces.json entries (mume:14119973, mume:4061045); revert the FLAT_RUN / LIP_WANDER / LIP_TEAR hunks of src/runtime/world/waterfalls.gd.
Found refresh: not needed.
Gate (batch, once): tools/quick_gate.sh deck_level_smoke farm_house_smoke falls_hand_smoke waterfalls_smoke bridges_ground_smoke under_bridge_smoke props_smoke great_gates_smoke: FAILED, 10 of 11; the one red, bridges_ground_smoke (113774 stranded, 118068 hanging: two rope bridges), fails the same on the base 6c2398c13 with this change set back, so it is not this batch's.
State: needs-verification (the height waits for the bake). For the user's eye: J-MAPEDIT.25's views, -12353-eyes first.

### 2026-10-18 mapedit8 (the fall's height, about 9 over the pool)

Not done: no height statement can do it with the water code as it is, and the brief keeps the water code untouched. The fall is the hand
fall 12354 -> 12353 (readings.json `waterfall`, world_bake.hand_falls()); water_bake.hand_fall_levels() raises the top's reach at most
HAND_RISE (0.5) over its lowest floor and never over the reach above it (12362's, 2.455), and drops the foot HAND_FALL (1.6) under the
top; water_floors() then holds every room of water at its reach's level. A statement `above 12354 12353 by_at_least 9` would raise the
solve's floor of 12354, and the water stage would put it back to about 2. There is no "falls step" in bake.json. Heights now: pool 12353
0.755, cascade 12354 1.897, river above 12359/12360 2.154, 12362 on 2.455, the lake downstream 0.08. Doing it needs either the whole
Glanduin upstream raised about 7 (a long reach, many rooms) or a falls step in water_bake (HAND_FALL from the hand fall's own height):
a water-code change, its own scope. No edit; undo: none.

### 2026-10-25 settled with the waterfall rework (MAPEDIT.108 round 2, branch feat/waterfalls)

The user, verbatim: "Settle mapedit 25 with waterfall rework". Settled as a low fall with a cave mouth behind it for the east exit
"cataract": the height stays the bake's (the named step 12354 -> 12353, 1.6 on the shipped bake; the water code holds the top's reach
to HAND_RISE, see 2026-10-18); the 9 units the words ask are not pursued. What the rework gives it: the curtain (WaterReaches' named
step, the river's whole width at the lip) in the new falling-water shader, its foot's foam ring and spray (WaterCrash), the river's
current and foam above and below; and the hand's `behind: "opening"`, which was dropped once the reaches drew the fall
(Waterfalls.measure() deferred to them with the entry's opening), drawn again behind the reaches' lip line (Waterfalls.lip_of(),
REACH_BEHIND). Seen (off screen, shipped layers, main's land): the opening reads as a dark low hump through a curtain only 1.6 high,
more rock than cave from the high orbit. Pictures: /home/aza/mume/storage/tmp/waterfalls2/{before,after}/12353.png, 12353-low.png,
12353-eyes.png. Undo: the readings.json entries mume:14119973 and mume:4061045 as before (unchanged). Status: needs-verification
(the user's look).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; settled in MAPEDIT.108
