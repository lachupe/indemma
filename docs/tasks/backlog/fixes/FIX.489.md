---
id: "FIX.489"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/ui-batch-1129"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.489 — HUD: the dark backdrop behind the portrait and the room info panel is laid twice (double-blackened where they overlap); remove the double, most likely the backdrop entirely
## Goal and scope

The user, 2026-11-13: "The background behind the avatar and its info panels is kind of double-blackened at the moment. Seems once for the avatar itself and once for the room info. At least remove the double blackening. Most likely remove it fully."

Seen on every screenshot of the evening: a dark gradient behind the portrait/vitals block (top left) and a second dark gradient behind the room info panel overlap, so the area where both lie is darker than either (two stacked backdrops). Related: FEAT.266 corner grounds (src/runtime/hud/hud_fade.gd GROUP_ALPHA, docs/current/ui-style.md).

## Acceptance

- One backdrop at most behind the top-left HUD group: no area is darkened by two layers.
- Default: no backdrop at all (the user's "most likely remove it fully"); text stays readable by its own outline/shadow as ui-style.md says. If readability suffers, keep one shared backdrop and ask the user.
- A rule test: no two HUD backdrop layers overlap (checks the HUD scene, not pixels).

## Validation

quick_gate; a capture of the HUD over a bright and a dark scene only when the user asks.

## Decisions and evidence

User screenshots 2026-11-13 evening (Foothills 117803, Tower Room 116158, Cobblestone Street 13303).

## Handoff / resume

Decided by Fable, 2026-11-14: one shared ground (option B), not full removal yet: the frame ground (0.85) and the room card ground (0.78) were two gradients each darkest at its own top, read as two layers; one ground at the room 0.78 (HudFade.ROOM_ALPHA) under both, from the top to the card foot, easing out below. Full removal waits on FIX.457 (dim text on sand already fails 4.5:1 at the room ground; ui-style.md allows text_dim only on 0.6 or more). The portrait silhouette fill (avatar_portrait.gd GROUND) is not a backdrop and stays. Question for the user: one ground now; remove it fully once FIX.457 makes bare text readable?

Updated: 2026-11-14, ui-tickets session (arch worktree ~/mume/mume3d-ui-backdrop)
Commit: branch fix/ui-489-one-backdrop
Implemented: HudCorners draws one top_left ground for the player frame and the room card (bleed, ROOM_ALPHA); docs/current/ui-style.md table follows.
Validation: tests/hud_corners_smoke.gd (b2): one ground per screen corner (the log over the command row the one pair) and no two ground rects overlap, plus its existing deepening, seam, centre and daylight contrast rules over the one ground; hud_edges_smoke names it. No capture (the ticket: only when the user asks).
Next action: land; the user looks and answers the question above.
Blockers / unverified: no look in game.

### 2026-11-29: the double is gone on main (ui-batch-1129)

Checked against main: HudCorners draws one `top_left` ground under the player frame and the room card (b2974d592);
tests/hud_corners_smoke.gd forbids two overlapping grounds. In the off-screen pictures no area of the top-left
group is darkened twice (storage/ui-batch-1129/FIX.489-top-left.png). Full removal of that one ground is NOT done:
Fable's 2026-11-14 call ties it to FIX.457 (dim room text on bright sand fails 4.5:1 without it), and the user's
answer to that question is still open. No code change.
Closed 2026-11-29 on the user's word ("Close the records"). Landed 89ffa12cb (fix/ui-batch-1129); evidence in this record's handoff and storage/ui-batch-1129/; its named smokes pass on main 751b0fca4.
