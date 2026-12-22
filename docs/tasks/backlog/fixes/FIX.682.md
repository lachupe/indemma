---
id: "FIX.682"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.974"
closed: "2026-12-21"
---

# FIX.682 — Ruined rooms on a storey the cave shell does not draw look into the void (120784, 60832, 119035)
Area: bake / cave shell, block B2 (rock behind a ruined kit's gaps)
Depends on: fix/b2-owner-rule (B2 rule 2, closing faces) landed first
Owner: unassigned
Branch / worktree: none yet (diagnosis on docs/b2-void-ruins)

## Goal and scope

**Problem.** Three ruined rooms are the only ones left by B2 rule 2 whose broken walls look into black void. Each is a
roofed INDOORS room with a ruined kit (`kkkk`), alone on a storey where the cave shell draws no room:

| room | frame | storey | kit | sides open into void | its neighbours on that storey |
|---|---|---|---|---|---|
| 120784 Old House | entrance-to-the-ruins | 0 (shell draws only -1) | mannish_ruined | west | N 120785, S 121512, E 120782 (all built; E is a way, "arch/ruin"); west: nothing; hidden hatch down to cave 121530 |
| 119035 Dilapidated Cottage | down-a-wet-tunnel | 0 (shell draws -1, -2) | mannish_ruined | north and south | the only built room of the frame; W door to land 118841 (a way); N/S: nothing on storey 0 (cave rooms 119037, 119039 are on -1/-2); hidden hatch down to 119036 |
| 60832 Storage Closet | dunland | -12 (shell draws -9 to -1) | dwarven_ruined | east and south | W 60229 (secret door, a way), N 60227 (built); east and south: nothing on -12 |

Each void side is `broken_wall` (a gap of the ruined kit, no way): `tools/cave_owner_census.py` on branch fix/b2-owner-rule
reports exactly these three as `ruined_gaps_void`, 5 sides (3 rooms). The census's owner answer for all three: "built"
(kit walls, by the kit stage; the shell does not own their walls). Room 60832 sits in a 13-room built complex (dwarven, defiled:
Sacrificial Chambers) on storey -12; its kit neighbours close their own sides, so only the sides facing no room are open.

## Mechanism

A storey-blind rule and a storey-aware rule disagree:

1. `bake/frame_land.py:385` shell_rock() and `bake/cave_shell/rooms.py:382` surround_gives_way(): the runtime surround
   (`src/runtime/world/surround_field.gd:396` shell_at(), one 2D plane per frame, over every storey) gives way wherever a
   point is nearer a shell room than any other room, whatever the storey. The cell beside each ruin lies over a cave
   room of the storey below (121546 Choking Darkness -1, 119037 -1, the dunland caves), so the surround draws no rock there.
2. `bake/cave_shell/rooms.py:425,431` closing_sides() (B2 rule 2): `drawn = {storeys with a shell room}`; a ruined room
   whose storey is not in `drawn` is skipped (`room.storey not in drawn`), and the shell meshes per storey from a field of that
   storey's shell rooms (`bake/cave_shell/field.py:147` closing_rows(): rows only of a storey that has a field,
   `rooms.py:143` Place.storeys() = storeys with shell rooms). So no face is stood.

Result: on a built-only storey inside a shell frame, nobody owns the rock past a ruined kit's gaps: the surround has given it
to the shell, the shell does not draw that storey. The census's first-class void test (`tools/cave_owner_census.py`
sides_into_void()/line_void(): `across is None and gives_way` and no planned closing) finds the sight lines leaving the file.

Measured map-wide (this diagnosis, same data as the census, read-only): built rooms with a kit side that has no way, no room
across, and `surround_gives_way` true, on a storey with no shell room: 26 rooms = these 3 ruined + 23 whole-kit rooms (dwarven,
mannish, numenorean; their own walls close them from inside, so no gap, no void; ex. dunland 60222-60233 on -12, old-mine
17646/17647/120163, front-entrance-of-a-tower 113505/113507/113516, 120749 Atop a Bell Tower). Rule 2 closes 63 other
ruined rooms today (storey drawn), so these 3 are the whole of the class.

## Proposed rule (not implemented)

One cause: the surround's "gives way" is a fact about a 2D column, the shell's drawing is a fact about a storey. A built room
on a storey the shell does not draw has the shell's rock past its side in neither answer. The rule must make the two
agree. Two candidates; pick one, decided by the coordinator or Fable:

**Rule A, the surround keeps its rock where the shell does not draw (preferred; fixes the source).** `shell_rock()` marks a
point the shell's only if the shell draws a room at the storey of the nearest kept room. In practice: the "kept" rooms
(`others` in nearer()) beside which the plane stops, gain a room-of-an-undrawn-storey reach; a column over a cave stays the
shell's only for storeys the cave draws, and a point beside a built room of an undrawn storey stays the surround's rock
(its own faces and ground, as before FIX.652). One change in the plane (bake/frame_land.py, frame_land.bin), the census follows
(it calls the same function), `closing_sides` needs no change. Touches 26 rooms' outsides (3 ruined, 23 whole-kit: their outer
faces get surround rock behind them instead of nothing), no room's owner. Risk: a surround face over a cave column that a lower
storey's shell draws (the plane is 2D; a ruin above a cave): the surround's rock must stay above the shell's ceiling, not
cut it; needs one preview of 120784 and 119035 (the two ruins above a cave).

**Rule B, the shell stands the face on any storey a ruined room is on (smaller, treats the symptom).** Drop the
`room.storey not in drawn` gate in closing_sides() and let `Place.storeys()`/`closing_rows()` give a storey that has closing rows
but no shell room a closing-only field. Touches exactly the 3 ruined rooms (the census class), 0 others. Risk: a flat slab
of rock beside a ruin on the open street (120784 west, 119035 north/south stand in town or a wood, above a cave): a
rock face in the open air; fine inside 60832's built crypt complex.

Either way: skip sloped ways, stairs, hidden exits, far exits and open shafts exactly as rule 2 does (Fable verdict (a), reuse
B1's jamb code, one face a side).

## Acceptance

- `tools/cave_owner_census.py` reports `ruined_gaps_void` 0 (today 3, after B2 landing) and `double_wall` unchanged (16).
- Proof rooms 120784, 119035, 60832: the gap sides show rock (A) or a rock face (B), not void, in a preview capture.
- Good rooms unchanged: 102841 Guard Chamber (angmar, mannish_ruined, storey 0 drawn, closed by rule 2 already) keeps its
  face; 34294 A Marble Tunnel (Moria) keeps its kit; one whole-kit room of the 23 (e.g. 60222 Crypt Entrance) keeps its walls.
- A contract test on the rule, not on room lists (AGENTS.md principle 2): "no ruined kit side of a built room faces no rock
  where the plane gives way", checked on any map.

## Validation

Census before/after (report only), `tests/test_cave_shell.py` + `tests/test_frame_land.py` for the rule, one trial bake of
entrance-to-the-ruins, down-a-wet-tunnel and dunland (shell bake: needs the coordinator; do not run a preview bake alongside a
package). Pictures first, tests after (user rule 11-16).

## Decisions and evidence

- B2 notes (read-only, not in the repo): storage/blocks-1128/BLOCKS.md section B2; B2-census.md; B2-dry.md ("Left after rule 2
  (ruined_gaps_void 3)": the three rooms, roofed on a storey where the shell draws no room, "the shell plane is one plane over
  every storey (frame_land.shell_rock())", "needs a ticket"); B2-fable-verdict.md (a): rule 2 safe, closing face skips sloped
  ways, stairs, hidden/far exits, open shafts, shares B1's jamb code.
- Code read: branch fix/b2-owner-rule at eb78011a6 (bake/cave_shell/rooms.py closing_sides, surround_gives_way; field.py
  closing_rows; tools/cave_owner_census.py sides_into_void). Data: the baked world and the current map in the store, a
  read-only run of the branch's code (census and a count script) in scratch, nothing written to storage.
- No decision taken here; the user-facing question (a rock slab in a street vs the surround's own ground) is for Fable/coordinator.

## Handoff / resume

Updated: 2026-11-28 (Europe/Riga)
Commit: see the commit that adds this record on docs/b2-void-ruins
Implemented: diagnosis and proposed rule only; no code.
Validation: census run on the branch's code against the baked world; 26-room count by a scratch script (same rule as closing_sides).
Next action: coordinator picks Rule A or B; land after fix/b2-owner-rule.
Blockers / unverified: the real picture of the three rooms is not looked at (no capture was allowed); the Rule A risk above is a prediction.

## State 2026-12-17 (old-bugs batch 11)

Still open on main c52e8a20d8: bake/cave_shell/rooms.py closing_sides() still skips a room whose storey the shell does not draw, and
bake/side_pieces/frame_land.py shell_plane()/shell_rock() is still one plane over every storey. FIX.974 names this record's root ("one
plane per frame over every storey"), and the bake reshaping coordinator chose for it on 2026-12-07 option (B), a plane per storey, on
its own branch, sized first: that is this record's Rule A in form. So no separate fix: this lands with FIX.974 (the plane file and its
runtime reader change, a bake). tools/cave_owner_census.py, the acceptance's census, is not on main (it lived on fix/b2-owner-rule);
FIX.974's branch should bring a census or a rule test for "no ruined kit side faces no rock where the plane gives way".
Pictures wanted after FIX.974's bake: 120784 from inside toward west, 119035 toward north and south, 60832 toward east and south.

## Superseded 2026-12-21 by FIX.974

Its own text: no separate fix, this lands with FIX.974. Audit 2026-12-21, reviewed by Fable.
