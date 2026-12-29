---
id: "MAPEDIT.1578"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Once the secret is found the stair is seen from the upper rooms 5400 and 109557 as a ramped cut in the floor; before that the floor is whole"}
topic_plan: "self"
fast_check: "cave shell tests"
deep_check: "cave secret smokes and pictures after a bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
landed: "db18f0915337 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1578 — Open the floor above a doored stair once its secret is found (5400 over 5424, 109557 over 109560)

## Request

Request: once the secret stair is found, open the upper room's floor above it so the stair is seen (from MAPEDIT.741)
Rooms / stable keys: 5400 over 5424, 109557 over 109560
Expected result: see Scope 2026-12-27

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- After the secret is found, the stair is seen from 5400 and 109557 as a ramped cut in the floor.
- Before it is found the floor of both rooms is whole and nothing gives the secret away.

## Validation

Capture rooms: 5424, 5400, 109560, 109557
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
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

## Scope 2026-12-27

From MAPEDIT.741 (branch claude/mapedit-741-stairs): a doored walked flight now runs from a leaf in the shared wall into the upper room, under its floor. Both stairs: 5424 up to 5400 (stairs) and 109560 up to 109557 (slope). Not built: once the secret is found, seen from the upper room the stair lies inside solid floor, only its top at floor height. Wanted: a ramped trench in the upper room's cave shell, cut along the flight's run, shown only once the secret is found (ADR 0506: uncut until found). Where: bake/cave_shell/rooms.py collects the hidden flight, secrets.py cuts from the run rather than a room side without flattening the ramp, the client shows it keyed by room:down (CaveSecretDraw, CaveSecretFaces). The first bake with 741 must show: the run's ends (expected from old data: x 4728 to about 4734 for 5424/5400, z 936 to about 928 for 109557/109560), the leaf in the wall from the lower room, the steps behind it when open, and the upper room not worse than before. Capture views: inside:5424:orbit:90:1.1:30, east:5424:side:east, upper:5400:side:west, over:5400:orbit:90:1.1:26, and the same pair for 109560 and 109557.

## Design 2026-12-27

Looked into, nothing built: bigger than the scope above. Design: <storage>/mapedits-1227/ten/work-1578.md. Cause: place_of() in bake/cave_shell/rooms.py puts a hidden stair or slope into hidden and vertical but never into secrets, so no patch is built; the client already accepts a key room:down. Order: (1) the secret cut in the shell shader is plan-only and would also cut the storey below: test the storey, as its own change; (2) a trench along the flight's run (rooms.py record, a floor term for the patch only, a box from the run in secrets.py, scheduling in step.py), with a test that an unfound secret leaves the upper shell byte-identical; (3) the figure's floor height and collision over the open trench. Start after MAPEDIT.741 is baked and its stairs are seen in pictures.

## Note 2026-12-29

Built on mapedit/1578-secret-trench-1229 @ 48f2ec5dbf: once found, the hidden stair from 5424 gets a ramped cut in 5400's floor, and the walk follows an even slope at both stairs (5424/5400, 109560/109557). Not built: the standing height over the open cut, so a figure there would hover (up to 3 in 5400, 4.6 in 109557). Not seen in a bake or in Godot. Gate and independent review are running. Notes: storage/mapedits-1229/work-1578.md.

## Review 2026-12-29

Independent review of 48f2ec5dbf: LAND. 5400:down is the only new cut on the map; the even slope reaches exactly the four ends of this ticket; unfound, the rock is byte-identical. Hover: FIX.2336. Look at in the game after the bake: do the arrow and the fill light of the hidden stairs in 5424 and 109560 show while not found? The code builds them today already, by geometry inside the rock.

## Note 2026-12-30

Pictures of main 39ef2040aa (world of wide1229b), stair unfound and found. Unfound: 5424, 5400, 109560 and 109557 show whole walls and floors, no arrow and no light. Found: 109557 right, the floor opens onto the steps down to 109560. 5424 right, its door shows in the east wall. 5400 NOT right: the floor is cut, but from inside the room a lit green grass surface lies across the cut and hides the ramp (view 5400 eyes west); from above the cut looks dark. Its own fix ticket is filed. Views from above place the figure mid-room, so standing on the ramp (FIX.2336) is not shown by these pictures.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
