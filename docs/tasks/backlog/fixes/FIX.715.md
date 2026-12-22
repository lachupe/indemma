---
id: "FIX.715"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.715 — Exit openings are not plain black and fit their opening
## Goal and scope

The user, 2026-11-29, on exits up and down: "General exits: the black oval/circle/square marking the exit must fit the opening, and should NOT be plain black: some colour variation, some depth."

Every dark exit opening is drawn flat dark today: the floor-hole lining (RoomWaysBuilder, flat DARK 0.08,0.09,0.09), cave_mouth.gd HOLE_DARK (flat funnel), portal_icon.gd's flat dark openings, and the black square, oval or circle markers. Only cave mouths have a shaded dark (src/runtime/world/shaders/mouth_dark.gdshader, FEAT.224). One shaded dark for all of them: a rim haze, colour variation, depth falloff, like mouth_dark. And each opening is sized and shaped by what it opens (a hole, a hatch, an arch, a door), never a fixed oval or square.

Children: FIX.524 (way down as a black upright square), MAPEDIT.980 and MAPEDIT.982 (black square opening on sides). Parent: FEAT.272 (S7 the exit marker).

## Acceptance

- No exit opening anywhere is a flat plain black; each shows colour variation and depth (lighter at the rim, darker inside), in the same dark as the cave mouth.
- The opening's size and shape follow its opening (a round hole is round, a hatch a rectangle with its frame, an arch its arch), not a fixed oval or square.
- One shared shader include is used by every opening kind (not one material); the flat DARK constants are deleted.
- It does not glow at night (the dark is unshaded; check).

## Validation

Captures of a floor hole, a cave mouth, a portal icon opening and a side opening before/after at the play camera; a rule test that no opening builder uses a flat dark constant (ratchet to 0). Needs a bake only where the openings are baked; client-built ones need none.

## Decisions and evidence

- Owned: src/runtime/rooms/room_ways_builder.gd, cave_mouth.gd, portal_icon.gd, src/runtime/world/shaders/mouth_dark.gdshader.
- Fable review 2026-11-30, applied: one shared shader INCLUDE, not one material. mouth_dark is an upright arch; a floor hole seen from above needs a recessed shaft with shaded walls. The rim distance is driven from the mesh UV so any shape fits. It does not wait for the S1 census. First step: find, with a capture, what draws the "black square/oval" markers; then split into client openings (hole lining, cave funnel) and side markers (MAPEDIT.980, 982, possibly baked).
- Track: FEAT.272 (ways up and down, 2026-11-29), step S7.

- 2026-11-30 (Cities Icons; Coordinator approved, overnight, simple calls logged here):
  - The captures (storage scratch, fix715/before) found the real drawers: not the named constants (RoomWaysBuilder DARK was a shaft
    bottom's vertex colour; HOLE_DARK the funnel of 518's mine shaft, a flat black pit in a ring of boulders), but 13 unlit near-black
    fills: cave_mouth (plug, funnel), portal_icon (stair well, hollow under roots, barrow doorway, a wreck's hole), hill_door, inlay_door,
    burrow_door, lean_to, chimney_depths' mouths, place_envelope's recess backs, rock_mass's veil, waterfalls' opening behind a curtain,
    and the ways' shaft bottoms. 14934's tunnel arch was one of them; 15868's black was the camera inside a rock.
  - One shader, opening_dark.gdshader, its colour in opening_dark.gdshaderinc; one API, OpeningDark (src/runtime/render): volume(mesh,
    axis) for a box, half sphere or cylinder behind its opening (the rim from the mesh's own bounds, so it fits whatever shape the
    drawer gives), arch() for an arch panel (the cave mouth's inset and the rock's veil, UVs in the opening's units), flat() for a
    bottom (UVs 0..1), fan() for a fan of the opening's own outline (vertex colour 0 at the foot, 1 on the outline). mouth_dark.gdshader
    is deleted (it was the arch case).
  - Lit, diffuse only, no specular, no emission: the old fills were unlit, so their rim haze would stay bright at night; lit, the dark
    goes down with the light round it. A look call for the user with the sheets.
  - Rule test tests/test_opening_dark.py: no unlit near-black fill in src/runtime outside OpeningDark (13 on main, 0 here); the cave
    shell's unseen rock (a void under Discovery mode, not a way in) is the one named exception.

- 2026-11-30, follow-up (branch fix/opening-dark-518, after f7c898762 landed): 518's black square was none of the 13: it was
  WayBuilder.throat()'s "Mouth/Dark", the hole a buried way down cuts on the land, painted near black in its vertex colour under the
  ways' shader, and GroundWayBuilder.mouth()'s disc the same. Both now OpeningDark (flat with UVs across the cut; fan). The rule test
  also forbids a near-black vertex-colour fill (set_color); Durin's Chimney's plate far down its shaft is a named exception (dark only
  by design, MAPEDIT.22). The colours were too low once lit (a rim haze at a fifth of the rock read as black): the haze now near the
  rock's own colour, the deep lifted off black with noise; a flat hole deepens toward its middle. Sheets: 518 before/after day and
  #hour 23, 14934 (storage scratch fix715/sheets).

## Handoff / resume

Updated: 2026-11-29 CET
Commit: docs only (branch docs/tracks-msgs-exits-1129)
Implemented: nothing; ticket filed from the track plan docs/plan/tracks-messages-and-ways-2026-11-29.md
Validation: none (text only)
Next action: Capture what draws the black square/oval markers, then the shared include and the client half (hole lining, cave funnel, portal icon); side markers follow.
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: d23e4714d (2026-11-30) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ticket note: landed d23e4714d (2026-11-30); 044a326901 FIX.524 opening on the land
