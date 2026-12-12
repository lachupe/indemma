---
id: "FIX.672"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "758a55f056de 2026-12-09"
stage: "shots"
stage_note: "landed 2026-12-09; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.672 — See-through lens: smaller, clears only what stands between camera and player
## Goal and scope

The user, 2026-11-27: "improve the see through lens, make it a bit smaller and make it NOT remove the things behind the
player figure and on the sides. Only the ones in the way between the camera and the player".

The lens is the cone of what is left out between the map camera and the figure: SightClear (sight_clear.gd) and its
shader twin palette_canopy.gdshader (leaves, `foliage_amount()`), plus the cave rock's top cut (cave_shell_draw.gd
CUT_RADIUS, cave_shell_top.gdshader). Old: leaves' cone 8 units wide at the figure and it ran on 0.5 of that (4 units)
past the figure, over the room behind it. New: 6 wide, ends at the figure's middle. Cave rock top cut radius 5 -> 4 (it
already ended at the figure). The palette sight cone (1.6) already ends short of the figure and is unchanged.

## Acceptance

- A leaf behind the figure, or beside the camera-to-figure line, is never left out; one on the line in front is.
- Leaves' cone smaller (8 -> 6 at the figure); one function (SightClear.foliage_amount) twinned by the shader.

## Validation

tests/foliage_clear_rules_smoke.gd (behind, beside, in front); tests/landscape_view_rules_smoke.gd; tools/quick_gate.sh on arch. Look at it in play: not verified by picture.

## Decisions and evidence

Decided by the coordinator, 2026-11-27 (the user's "Only the ones in the way between the camera and the player"): lids
follow the same rule. MapRoof.looms() (every lid within 26 units of the figure at close zoom, any side) deleted with
CLOSE_ZOOM, CLOSE_REACH and MARGIN; MapRoof.blocks() now asks SightCone.covers_box() (the cone from eye to figure, the
leaves' SightCone.cone_at()): a lid fades only between the camera and the figure within the cone's radius, never behind
or beside. Walls (Chamber.fades(), plane separates camera and subject) were never a copy of the lid rule and are unchanged.
Pre-existing, not this ticket: tests/buildings_smoke.gd lid_fit_checks fails on origin/main 2324107f4 with the map
(MapRoom_11365 DoorFrame DoorLeaf, DoorLeafB, InlayRecess 1.25 and InlaySlab 3.65 reach into the lid of building 12035);
same four lines on this branch. Run 2026-11-27 on the test machine, log indemma-quiet/buildings_smoke-180715-1650015.log
(job main672-bsmoke2). Without --map the test skips lid_fit_checks and passes.
Tests: tests/foliage_clear_rules_smoke.gd (covers_box: front, behind, beside), tests/buildings_smoke.gd (lid blocks()).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 57f7b0ba5 (2026-11-27) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Walls follow the cone (2026-12-09, fix/near-fade)

The user, 2026-12-09: "sides get too transparent when you get too close, esp in the miniatures". Cause: the walls were the one reader left
outside the cone. A wall faded when its plane, endless, parted the camera from the figure and a wall 3.2 units tall would fill 5.5 % of
the screen there: so, zoomed in, every wall in the same line across the view faded (the bake's kit walls within 48 units), and a
miniature's walls, a tenth as tall, were measured as full ones and faded by the dozen.

Now `Chamber.fades()` takes the wall's foot from end to end and the scale its room is drawn at: it fades only when its plane parts the
two, it stands tall enough on the screen at its drawn size, and it stands in the cone from the camera to the figure
(`SightCone.covers_span()`, the lids' cone at the wall's scale). A room's walls (`Chamber.update_wall_visibility()`) and the bake's kit
walls (`SideKitDraw.fade()`) both ask it. A faded wall shows as before (0.24).

Test: tests/wall_fade_cone_smoke.gd (made rooms at full size and at 0.09: in the way fades and is still drawn, beside and behind stay
solid, a miniature seen from a full room's distance keeps its walls; kit walls the same). Not verified by picture.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (758a55f056 2026-12-09 Walls fade only in the cone from the camera to the figure, at their dr); not re-verified by picture.
