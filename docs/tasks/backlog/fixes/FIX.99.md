---
id: "FIX.99"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.99"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1466-1473"
closed: "2026-12-17"
---

# FIX.99 The Hidden Camp's rock cap is not seen from the room it is entered from

## Current triage

Hidden Camp cap visibility issue untraced; reproducible fixed room/view should guide diagnosis.

Evidence: ["TODO.md:1466 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1466–1473

- **FIX.99 The Hidden Camp's rock cap is not seen from the room it is entered from** (F M · U M · I S · C M) *the
  off-screen pictures of 2026-10-08 (07-rock-cap-c, from Narrow Trail 15689; again at zoom 45 on branch `looks`);
  not chased*. `patch:mume:6418369` (two rooms joined to the world only by long exits, drawn as a cave) has its cap
  built (`RockCap`, 18.2 across, 4.6 tall) and is one of the 18 caps with a door for their only way in, yet from
  15689 at zoom 21 and 45 the place is a small roofless grey walled room with the body at its door, and a dark
  smudge lies on the ground south of it. Leads: the cap is see-through or off while the body stands at its door (as
  a lid is); whether a camp is under rock at all (its rooms' skies). Risneth's mound (cave:mume:437789, from 8021)
  is right: its opening is a tall dark cleft facing the room, seen edge on by the map camera south of it.

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`): diagnosed, not changed

Reproduced headless (probe `storage/night-2026-10-15/ground/probe_hidden_camp.gd`, the window built round Narrow Trail
15689 at zoom 21 and 45). The cap is built and visible, but **faded the whole time**: `cap_faded` true at both zooms.

Cause: the place is drawn *inside* the room it is entered from (`patch:mume:6418369`, `inside: true`, footprint 7 x 7
at (0, -4.5), i.e. the south half of 15689; its one room is Hidden Camp 15690, under rock). Its rooms box runs from
1 unit south of 15689's middle, where the body stands, to the room's south edge, and the rock's north flank and the
door's dark ("Mouth") rise 4.6 right in front of the body. The map camera stands south of the body (eye 21 south,
42 up at zoom 21), so the line from the eye to the body passes through the rock: `LocalSpaceRoot.update_lids()`
(src/runtime/world/local_space_root.gd:1430-1432, box grown by CAP_MARGIN 1.5, which also contains the body's own point)
fades it, and a ray against the rock's own mesh confirms it really hides the body from its feet up to 1.4. So the
rule does what it says ("see-through where it stands between the camera and the character"); what is wrong is where
the place stands. Risneth's mound (from 8021) is right because its rock is north of the room, behind the body. The
"dark smudge" is probably the faded opening's dark (`Mouth`), which is faded with the rock and stays dark.

Proposed fix, **for the user to choose** (no new control needed):
1. Seat a place drawn inside its room (`inside: true`) in the half of the room away from the map camera's usual side
   (north), its door towards the body; by hand for this one place (its space's `footprint` in spaces.json), or as a
   rule for every inside place under rock.
2. Or make the footprint smaller and further from the room's middle, so the body standing in the middle is not
   right against it.
3. Or keep it as it is (the rock is in the way of the character, so it is see-through).
Option 1 by hand is a small map edit; option 1 as a rule changes every inside cave's seat and wants a census.

Capture rooms: 15689

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> From Narrow Trail 15689 no rock cap is seen: south of the body there is only a faint grey see-through rectangle where the Hidden Camp should rise. The note says diagnosed, not changed; the user's choice of fix is still open.

Look at: room 15689, the south half; the user still has to pick one of the three proposed fixes

Pictures:

## Closed (2026-12-17)

The user, asked how to fix it (move the camp north by hand, as a rule, a smaller footprint, or keep it): "Keep it see-through".
The Hidden Camp's rock over Narrow Trail 15689 fades between the map camera and the body as designed (cause found 2026-10-15);
no change. Closed by the user's choice.
