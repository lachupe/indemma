---
id: "MAPEDIT.40"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.40"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.40 — Tharbad's small palace (the Chief of Thieves): more room to the east, or one instance entered like a small house

## Request

Request: the user, 2026-10-16, with a screenshot from Master Road (11509) looking north at the white archway and the
small low building behind it: "In tharbad 11568 and 11571 and upper room may take more space to the east. And this
archway and small houses actually make little sense. May be this should be an instance after all, with an entrance as
in a small house?"
Rooms / stable keys (adra.xml): Master Road 11509 (CITY, 211,-197; north to 11567 through "a dominating white
archway"); the small palace: The Inner Yard 11567 (206,-196, a paved square with a fountain), The Waiting Room 11568
(207,-196), The Chief of Thieves' Office 11571 (207,-197), Dining Hall 11569 (207,-195), An Abandoned Cistern 11570
(208,-195). The way north from 11509 lands five cells west of it.
Expected result: either (a) 11568, 11571 and the room above them (11569) take more space eastward, so the palace
reads as one building behind the archway; or (b) the palace is one instance, its entrance from Master Road the white
archway / a small-house doorway, walked through. The processor proposes which (the user leans to b), with the
archway kept as the words describe it.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: FIX.227, MAPEDIT.6, MAPEDIT.38, MAPEDIT.39, MAPEDIT.40; owner mapedits-1016 (this branch); shared handoff /home/db/.config/Claude/side-session-notes/local_c4a5e84c-09bb-4ee5-9e9b-8673c05f7e45/mapedits-1016-handoff-2026-10-16.md
Map identity: /home/db/mume/adra.xml; group:mume:16383457 (hand, FIX.52 G): The Inner Yard 11567 = mume:16383457, 11568, 11569, 11570, 11571, The Chief's Vault 11572 (up from 11571); anchor Master Road 11509 = mume:3153083 north
Authoring frame / displayed frame: the space's own frame (MMapper cells 206..208,-197..-195) inside; Tharbad's frame (patch:mume:12076435) outside
Edit / owned layer entries: decision (b), as the user leaned: data/overlays/spaces.json spaces.group:mume:16383457 display miniature -> portal (tools/place_by_hand/tharbad.json, its evidence extended); the footprint (the cell straight north of Master Road), anchor and rooms unchanged; the Inner Yard's 1x2 hand line stays. The white archway is Master Road's own words prop on its north side, untouched, so the way north passes the archway into the house behind it. (a) was not taken: in Tharbad's frame the cell east of the palace's (212,-196) is a street (11512) and only 211,-195 north of it is free, so the palace could grow by one cell north at most, and would still be small rooms behind an arch.
Undo: set the entry's display back to miniature in tools/place_by_hand/tharbad.json (and drop the MAPEDIT.40 sentence) and apply it again
Undo restores: the FIX.52 G miniature at a third scale in the cell north of Master Road
Dependencies / unresolved choices: none; the outside is the rule's house icon (no palace model chosen; a model of its own would be a later choice)

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met headless: one portal of six rooms entered from Master Road north
Focused checks / batch quick gate: tests/gulf_tharbad_mapedits_smoke.gd (new, all five requests) and the batch's one tools/quick_gate.sh with havens_block_smoke, props_smoke, room_sky_smoke, local_spaces_smoke: see the shared handoff for the verdict and log
Found refresh: pending (designated writer, after landing): a hand space entry changed
Visual acceptance: not inspected; the user's look from Master Road 11509 (docs/revision.md)
Branch / SHA / dirty paths: claude/mapedits-1016-gulf-tharbad (worktree /home/db/mume/mume3d-mapedits-1016)
Status / next action / blockers: needs-verification: the user's look at the archway and the house behind it

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
