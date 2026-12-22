---
id: "MAPEDIT.82"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.82"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.82 — Small Village north of A Ridge in the Fields (8896): both states instances, one entrance

## Request

Request (the user, 2026-10-21, verbatim, standing at A Ridge in the Fields with both entrances on screen): "Is it razed and non-razed entrances? Actually, leave ONE entrance for the village and make both instances."
Rooms / stable keys: 8896 A Ridge in the Fields (mume:6773474), its way north a door. The Small Village, space `patch:mume:6773474` (rule displaced, 7 rooms 9190-9196: Inside a Small Village 9191 (mume:12440403), Blacksmiths, Wooded Pasture 9192, Inside a Barn, Main Hall, Sleeping Chambers, In a Watchtower; nested house:mume:12440403 and its tower). Its burnt state, the Razed Village, space `patch:mume:6773474>fp:4f7467503c1d` (6 rooms 113418-113423, entered at Inside a Razed Village 113418 = fp:4f7467503c1d). On adra.xml 8896 north leads to 9191 only; 113418 has a way south to 8896.
Expected result: both states are instances (not miniatures) with ONE entrance on 8896's north side: one mark, not two; the room MUME puts you in decides which state is shown. The cell north of the ridge is no longer taken by the village.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: single ticket; branch `map/small-village-one-entrance`, worktree `../mume3d-village`.
Map identity: adra.xml (sha1 1c40107a...).
Authoring frame / displayed frame: the world frame (anchor 8896); each state its own instance frame.
Edit / owned layer entries: `data/overlays/spaces.json`:
- `patch:mume:6773474` added (hand): display portal, footprint `{"at": [5,5], "size": [4,4]}` (the spot inside the ridge's north-east corner the razed mark had), icon house with `model: "built"` (the icon's own shape: a small plastered house with its door), evidence quoting the user. Before: no hand entry; the rules drew it a miniature in the cell north of the ridge.
- `patch:mume:6773474>fp:4f7467503c1d` (hand, existed): `outside: "none"` added, evidence extended. Before: it drew its own mark (a ruin entrance model) on the same spot.
No client code change: two instances on one anchor already share the spot; `outside: "none"` (Avallone's) keeps the second from drawing a model. Regression check in `tests/local_spaces_smoke.gd` (`one_village_entrance()`, plus walks into both states from 8896).
Undo: delete the `patch:mume:6773474` entry and the razed entry's `outside` line (and its added evidence sentence); revert the smoke's additions.
Undo restores: the rules' miniature in the cell north of 8896 and the razed mark in the ridge's corner.
Dependencies / unresolved choices: the land under the freed cell keeps the old footprint's ground until the next world bake (found pass 1 -> bake -> found pass 2, FIX.217); a rebake is separate scope. Choice of the one mark (a house with a door, neutral to both states) made by the worker; a hand `model` or `icon` on `patch:mume:6773474` changes it.

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met headless: both states portals, both footprints inside 8896, only the intact village drawn outside, the cell north of 8896 claimed by neither; walking 8896 -> 9191 enters the Small Village, 8896 -> 113418 the Razed Village, and back (local_spaces_smoke).
Focused checks / batch quick gate (Arch, 2026-10-21): quick_gate with local_spaces_smoke, local_spaces_synthetic_smoke, instance_surround_smoke, instance_cache_smoke, portal_icons_smoke. Green: local_spaces_smoke (after naming the razed space by its layout id), instance_surround_smoke, instance_cache_smoke, scripts_compile, architecture, overlay_source. Red on main 1e1ef118c too (checked there, not this change): local_spaces_synthetic_smoke (knoll/crag/tor walls), portal_icons_smoke ("The mound stands at the footprint's land"), python test_readings_sides (test_crag_and_bank_counts, test_pinned_rooms).
Found refresh: pending, for the designated writer. A dry run here (tools/found_refresh.sh --dry-run): exit 0, 307 of 307 entries explained; this change explains only the seats of the two nested houses (house:mume:12440403 and its tower); the rest are "land changed" from earlier landings.
Visual acceptance: not inspected. The freed cell keeps the old footprint's ground until the next world bake.
Branch / SHA / dirty paths: map/small-village-one-entrance; SHA in the hand-over.
Status / next action / blockers: needs-verification: land, refresh found.json, rebake when due, user looks at 8896.

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
