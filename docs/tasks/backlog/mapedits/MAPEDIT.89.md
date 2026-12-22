---
id: "MAPEDIT.89"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.89"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.89 — Beneath a Small Bridge 17694: drawn as a raised square box beside the bridge, not under it; its way south jumps to 1198

## Request

Request: the user, 2026-10-23, with a screenshot from Upon a Slow Moving River 1201 after `mgoto 17694`: "I mean that
strangely looking square which does not fit into the picture. Thats the room beneath a small bridge, yes".
Rooms / stable keys: Beneath a Small Bridge 17694 (WATER, MMapper (57,-68,0)): "Directly above you some logs have been tied
together forming a crude bridge. The water flows quickly here ..."; north to A Flooded Tunnel 17693 (UNDERWATER, 
a space with a Portal (FEAT.105), the user 2026-10-23), south to Joining of Two Streams 1198 (WATER, (69,-77,0): 12 east, 9 south).
Drawn today: 17694 a raised square block of water and land in the river with the tunnel's mouth on it, beside the log
bridge (to its north-west in the picture), not under it.
Expected result: 17694 under the log bridge at river level, the bridge's deck over it (rule L-2b, as MAPEDIT.45's 8194
and FIX.159's rope bridge); the river runs through it without the square; the Flooded Tunnel's way in a mouth at the
water, still entered north; the way south to 1198 meets (close the 12-cell jump) or is drawn as the river's course.
Check the bridge room above (the room whose way down is 17694, if any) and the river chain 17694-1198-1200-1201.


Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24 audit:** a space with a Portal (FEAT.105); re-check after FEAT.105.

**2026-10-24 map-edit pack (branch mapedit/pack-2026-10-24):** done, a plain hand entry (the user, 2026-10-24: "just
move that specific room in that specific place, hand edit"), no rule change. tools/place_by_hand/mapedit89_small_bridge.json
writes into data/overlays/layout_hand.json:

| room | from (drawn) | to | why |
|---|---|---|---|
| 17694 Beneath a Small Bridge | the rule's one-room place (space:beneath-a-small-bridge, a 0.44 square at (69,-76.7)); MMapper (57,-68) | (69,-76,0), the cell of On a Small Bridge 5919802, under its deck | "Directly above you some logs have been tied together forming a crude bridge"; its way south to 1198 (69,-77) now one step |

space:beneath-a-small-bridge rejected (the raised square). The Flooded Tunnel's Portal now on 17694's north side, in its
cell. Proofs: space_dump --all 5 differences (these two spaces and 17694), --walker 2 (1198-17694 now a plain way, not a
crossing), `geo clashes` none. Undo: drop the spec's two lines. The bridge's deck over the water and the river's dip come
with the next release bake (the user's look then).
