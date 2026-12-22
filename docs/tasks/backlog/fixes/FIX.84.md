---
id: "FIX.84"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.84"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1633-1654"
closed: "2026-12-12"
---

# FIX.84 Bridges: what is left after the fix of 2026-10-07

## Current triage

Bridge rule fixes leave named cases; preserve residual water/deck contact and placement checks.

Evidence: ["TODO.md:1633 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1633–1654

- **FIX.84 Bridges: what is left after the fix of 2026-10-07** (F M · U M · I M · C M) *the user, 2026-10-05: "The
  bridges are broken"*. Landed 2026-10-07 (branch fix84-bridges; CHANGELOG): every bridge's deck is brought to the
  ground its ends lead to (MapLayout.settle_bridges()), stone where the neighbours' words say stone, and
  tests/bridges_ground_smoke.gd guards all 143 (21 stood with an end off the ground, 5 are left). Open:
  - **Seen on the screen: nothing.** The Redhorn's Bridge in the Pass (15265, by 15264) and Hobbiton's Bridge over the
    Water (2434, by 2433) are the first to look at.
  - **Hobbiton's bridge arches** (the user, 2026-10-07; branch fixes-batch-1): its ends stay 1.5 over the river, on
    its roads, and its middle rises 3.5 to BRIDGE_CLEARANCE, 5.0, by rule for any bridge whose banks cannot rise
    (MapLayout.arch_of(), BridgeArch; 1 of the 143). Not seen on a screen: the hump is steep (3.5 up in 8, about 35
    degrees at its steepest), the deck is a thin arched ribbon with no spandrel under it, and what else stands in an
    arched bridge's room (a way down beside the deck, things on the floor) is not lifted with it.
  - Five still stranded, named in the test's KNOWN_STRANDED: the Arching Web Bridge 108045 between its two Platforms
    above a Wide Chasm (107120, 108046; 1.9 and 2.1 off, cause not found) and the rope bridges High in a Tree
    (118068, 118069; 0.9 apart, one in the world and one in a miniature). Two ends lead nowhere over a drop (107120
    north, 3474 west).
  - Banks now take the whole step within half a room (the Redhorn trail drops 4.6 to its deck east of the bridge):
    steep, to be looked at. Under a dry bridge there is still a dark floor 4.5 below the deck.
  - LayoutLand.bridges_among() took 715 ms once, cold, on the loader thread: into P.15's check.
  - Map tests the change can reach and nobody ran: ledge, ground_model, ground_build, ground_diff, rectangles,
    seat_vertical, geo_tool, the pandora_* tests, town_sides, discovery*, roads, minimap, horizon, waterfalls,
    map_report, room_moves, overlay_keys, found_fresh, found_live_area, way_placement.

## Handoff

### 2026-10-15, night-leftovers (branch night/leftovers): triage of what is left, no code change

Each item of 2026-10-07 against main fe3c328c8:

- **Seen on the screen: nothing.** Still so; the user's to look at: the Redhorn's Bridge in the Pass (15265, by 15264)
  and Hobbiton's Bridge over the Water (2434, by 2433). Not a headless question.
- **Hobbiton's arch** (MapLayout.arch_of(), BridgeArch): the hump's steepness, the missing spandrel and what stands
  in the arched room (a way down beside the deck, things on the floor) not lifted with it: all drawing, for the
  user's look at 2434 first; not changed.
- **The five stranded of 2026-10-07**: mended (FIX.159, c40b6b3a2: none of 107120, 108045, 108046, 118068, 118069
  is stranded on main). The canopy's rope bridge is now in the Platform above a Wide Chasm space (b782bda3).
- **Two ends that lead nowhere over a drop**: KNOWN_HANGING 3474 (A Rickety Rope Bridge, west end 1.18 over the
  land), 107120 (north end) and 118069 (High in a Tree, the rope between two crowns). Whether such an end may stand
  out over a drop is the user's to say (tests/bridges_ground_smoke.gd KNOWN_HANGING's comment).
- **FIX.159's two decks stranded since the Y.1 bake (78d06d507)**, measured tonight
  (`tests/bridges_ground_smoke.gd --rooms=104816,118836 --controls --out=...`; storage/night-2026-10-15/leftovers/
  bridges-two.log and .tsv): both are rooms of miniatures drawn level, and the world rooms past their two ends now
  stand too far apart for a level deck to meet both within END_STEP (0.75):
  - 104816 Rope Bridge (bridge:rope@east, dry): deck 10.93; east to 104631, floor 11.21 (gap -0.59, meets); west to
    104643 over 104654, floor 10.45 (gap 0.75, stranded by a hair). The banks are 0.76 apart and the deck already
    stands about halfway.
  - 118836 Covered Bridge over Loseithel (bridge:covered_hide@north, over water): deck 9.23; north to 118837 floor
    9.76 (gap -1.49), south to 118835 floor 8.71 (gap 1.24): banks about 1 to 2.7 apart, the deck between them.
  Cause: not a seat that fails but a level deck between two banks the bake moved apart. Re-seating the miniature
  cannot mend both ends. What would: a deck that slopes from bank to bank (BridgeArch has the symmetric arch only:
  profile() is 0 at both ends; a tilt term plus the walk's height, lift_at(), would serve a deck whose ends differ),
  or the land under one bank brought to the other (the bake: not ours). A drawing change for two decks, so it wants
  the user's look and a decision first: proposed, not done. KNOWN_STRANDED keeps the two.
- **Banks take the whole step within half a room** (the Redhorn trail drops 4.6 to its deck east of the bridge) and
  **the dark floor 4.5 under a dry bridge**: drawing, for the user's look at 15265; not changed.
- **LayoutLand.bridges_among() 715 ms cold** on the loader thread: belongs to P.15's frame/startup work, not here.
- **Map tests nobody ran**: obsolete; the verifier's map tier has run them since.

Status stays open: nothing left here is contained headless work; what remains is the user's look (15265, 2434, the
arch), two decisions (hanging ends; sloped decks for 104816 and 118836) and P.15's cold cost.

Capture rooms: 15265

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (medium): handoff says landed/fixed and names main commit c40b6b3a2; main commit b41e0f63b: Records: FIX.191 done, FIX.1

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: legacy import; 2026-11-27 sweep names c40b6b3a2; 3a64151658 shots catch-up 12-07; later deck rules FIX.491/798
