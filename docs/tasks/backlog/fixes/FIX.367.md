---
id: "FIX.367"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.367 — A neighbouring room's side door shows in view, and the ground audit class g went green through an unexplained probe change
## Goal and scope

While the player stands in 111710 Blackened Outpost, the side door of a neighbouring instance
(SideDoor_space_emyn-nu-fuin_111718_2, built by rooms/entrance_models.gd) is drawn in view. The user's decision on
feat/fixture-props-v2: "let it show, we will fix it later"; the branch landed as is. Second problem: tests/ground_audit_smoke
class g fails on this door at d7d29c84e and passes at 3b541f4f5 only after tools/terrain_faults_probe.gd had its scan moved
into a helper foreign_frames() (plus a wait of up to 10 s until another frame's views and roots are hidden). Nobody can explain
why that made it pass, so class g may no longer catch the door (or a class of such leaks).

## Acceptance

- SideDoor_ pieces of an adjacent instance are not drawn while the player is in another room's frame.
- ground_audit_smoke class g catches a neighbour's visible piece again (shown by it failing with the door visible).

## Validation

tests/run_all.sh --no-cache ground_audit_smoke; stand in 111710 and look at the door.

## Decisions and evidence

Decision of the user at the landing of feat/fixture-props-v2 (3b541f4f5, 2026-11-04): land as is, fix later. Probe change:
d7d29c84e to 3b541f4f5, tools/terrain_faults_probe.gd (foreign_frames()).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: branch fix/367-side-door-frame-1217 (Refs only; the ticket stays open)
Implemented (the audit rule only, item 2): found.json puts 111710 Blackened Outpost and 111718 Ledge above a Plateau in the
same space, space:blackened-outpost. SideDoor_space_emyn-nu-fuin_111718_2 is that frame's own entrance into Emyn-nu-Fuin
(LocalSpaceRoot.configure_portal(): `space` names the space the door leads into, and the meta `side_door` names the outer
room it stands in). src/runtime/world/local_spaces.gd builds a side door only for a room whose frame is the window's
active frame, so the door is drawn in its own frame and in no other. Class g counted any visible LocalSpaceRoot whose
`space` was not the active frame, so it reported this entrance as another frame's piece (red at d7d29c84e). The
foreign_frames() refactor at 3b541f4f5 only waits up to 10 s for transient roots; a root still visible after that still
counted, so the green there came from the samples taken, not from the probe failing to catch (not shown by a run).
tools/terrain_faults_probe.gd now judges a root by the frame it stands in (root_frame(): a side door by its outer room's
frame, a space root by its space). An entrance in the player's frame is no fault. A side door whose outer room is in
another frame, or another frame's space root, is a fault and is named by its node.
Not decided (item 1): the user did not approve the door. At the 2026-11-04 landing they said "let it show, we will fix it
later": a deferral of a fix, not a decision that the door is right. What the door is is now known; whether it should show
is the user's question below.
Validation: tests/side_door_frame_smoke.gd (fast, synthetic) checks three cases. A door in the player's frame leading
elsewhere is no fault. A door standing in another frame is a fault. Another frame's own space root is a fault.
Next action: take an off-screen picture at 111710 looking at the door (SideDoor_space_emyn-nu-fuin_111718_2), then put the
question below to the user with it.
Blockers / unverified: no picture yet; acceptance 2 is shown synthetically only.

## Question for the user

At Blackened Outpost (111710) a door shows in view. It is not a neighbour's piece leaking: found.json puts 111710 and
111718 Ledge above a Plateau in one place (space:blackened-outpost), and the door is that place's own way out into
Emyn-nu-Fuin, standing at 111718. It is drawn only while you are inside the outpost's frame, never from anywhere else.
On 2026-11-04 you said "let it show, we will fix it later". Should this door show?
- Recommended: yes, keep it, since it is the outpost's real way into Emyn-nu-Fuin; if it looks wrong, the fix is its
  look or place (a ticket of its own), not hiding it.
- Or: no, hide it while you stand in 111710 (say why: wrong place, wrong model, or no door there in the words).
Picture: pending (111710 looking at the door).

## Answer 2026-12-17

The question: At Blackened Outpost (111710) a door shows in view. It is not a neighbour's piece leaking: found.json puts 111710 and 111718 Ledge above a Plateau in one place (space:blackened-outpost), and the door is that place's own way out into Emyn-nu-Fuin, standing at 111718. It is drawn only while you are inside the outpost's frame, never from anywhere else. On 2026-11-04 you said "let it show, we will fix it later". Should this door show? - Recommended: yes, keep it, since it is the outpost's real way into Emyn-nu-Fuin; if it looks wrong, the fix is its look or place (a ticket of its own), not hiding it. - Or: no, hide it while you stand in 111710 (say why: wrong place, wrong model, or no door there in the words). Picture: pending (111710 looking at the door).

The user's words (tools/accept.py, 2026-12-17-2313.json):

> done, close
