---
id: "FIX.632"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.632 — Doors with no baked leaf in Hobbiton and Bree
## Goal and scope

The off-screen UI captures logged 'DoorLeafDispatch: door ... has no baked leaf' in Hobbiton and Bree runs. Find which doors lack a baked leaf and why the bake gave them none; fix by rule so every drawn door has its leaf record.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: doors census (tools/doors_census.py) on main: a_door_no_leaf 0 on the open map. The logged lines come from a
doorway built where EdgeWays.door_on() gives {} (leaf ""), seen also in the Dwarven Halls of the Blue Mountains (a local space).
The error now names the room; the next capture run of Hobbiton and Bree names the rooms and the cause.

2026-11-25 (after the error named its room): other sessions' runs name five leafless doorways: 113504 east (Arnor Park -> Front Entrance of
a Tower), 1919 north (Frogmorton -> A Small Garden), 7990 west (The River House -> A Short Hall), 17262 west (Marble Archway -> Curving
Passageway), 17342 south. The first four have no DOOR on either face: they are ways into a legend's home (LayoutPlacement.door_only()),
which MapPresentation.boundary() builds as a door "with or without the map's DOOR", while door_entry(), from which the edge bake makes a
door's record and leaf, took only a DOOR. Fix: one rule, LegendHomeWay.is_door() (a legend home's way that its words do not make an open
doorway), read by both. Needs the bake (the edge table's door records).
Open: 17342 south is a hidden DOOR named "river" to an unmapped room (FIX.512's case). Its runtime record exists (EdgeWays._door_unmapped())
but the baked edge table seems to hold no face for an unmapped way; check after this landing whether it still logs, and fix in the edge bake.

2026-11-25 (solo warrior batch 3, branch fix/kit-door-leaves; decided alone, the user away): side_one_drawer_smoke's
"A door in a kit doorway the bake draws hangs its leaf in it (48 do not)" is this class. Cause: bake/side_frames.py model_leaf()
(MAPEDIT.971, 11-18) typed every entrance row of an inside-only kit wall (a building model's walls, seen from inside only)
"model", which SidePieces.entrance_of() reads as "the model holds its own leaf" (Vector2(NAN, 0)), so RoomSides never held the
doorway (DoorArch.hold()) and hung no leaf. Harmless while few buildings had models; FEAT.271 (cb401632f / b030b2ebe, 11-23/24:
every open-land building gets a model, 345 rooms) put Pipeweed Barn 117867, Tool Shed 118155, the Staddle trail's buildings,
Small_Cabin 110503, House_Ruined 117589 ... under models, and their kit doorways went leafless. Verifier: 0 at 4b17906d8 (11-22),
48 at a5a87b1c0 (11-24). Bisect not needed: the debug print of the entrance rows showed type "model" with a kit doorway mesh.
Decision (one rule): an inside-only doorway keeps its row's real type (the bake's look, ADR 0042); the leaf the room hangs carries the
building's rooms (InsideOnly.tag_leaves(), src/runtime/rooms/inside_only.gd) and shows and hides with its wall (SideDraw.follow_inside()):
inside, the kit doorway and its leaf; outside, the model is the door. model_leaf() deleted, its unit test with it.
Not this class: side_one_drawer's other red (255/256/104382/104401 sea-cliff openings, FIX.597/FIX.617, another worker's preview).
117677 west (FIX.597): Westhill Way and 120172 are not model rooms (no row in the edge table's models) and are not among the 48;
on the preview bake no kit doorway is leafless (142 doors, 0), so 117677's "no opening visible, a solid wall" is FIX.597's own
(town_sides), not this class. Left open here: 1919 north (a legend-home portal into A Small Garden, edges doors{} has no row:
DoorLeafDispatch "no baked leaf"), the Hobbiton/Bree half of this ticket; package s1125i (fix/legend-door-632) was landing it.
Preview: tools/preview_bake.sh --steps=sides --then=side_one_drawer_smoke: "Doors in the bake's kit doorways: 142, 0 with no leaf";
the smoke's only red left is the sea-cliff ownership check (255/256/104382/104401, FIX.597/FIX.617). The kit-door check stays red
on the gate until the landing bake (the gate reads main's side_pieces.bin).

After s1125i (main 6964a1ac6, 2026-11-25): the four legend-home doors (113504, 1919, 7990, 17262) log no error. 17342 south still did: the
bake gave 17342:south its thicket but laid the way as a door hidden from one face only (FIX.434), the seen face 3284 north an open ford with
no door record, so the game hung that empty record. Fixed by rule in s1125l (fix/seen-face-door-17342, main c35b2ba6e): side_portals.shared()
asks a door record of the seen face, else the way is a secret like any other (16 ways on the map; all ten probed had hung nothing).
After s1125l: 17342's capture logs nothing; looking south the unfound river way stands with growth either side of the gap and the NOT MAPPED
label beyond. Pictures: storage/ticket-shots/2026-11-25-632-after/ (17342-play, -eyes0, -eyes180; the four legend doors' captures were not kept, the verifier's capture takes them).

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-a
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the error names its room; LegendHomeWay.is_door() for boundary() and door_entry()
Validation: after s1125i (legend doors) and s1125l (17342) on main: captures of 113504, 1919, 7990, 17262 and 17342 log no "no baked leaf"
Next action: the verifier's look at the shots
Blockers / unverified: <explicit, or none>

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check (no pictures captured)

Look at: a door in Hobbiton or Bree (e.g. 113504, 1919, 17342) with its leaf drawn

Pictures:

Capture rooms: 113504, 1919, 7990

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the ticket is about a 'no baked leaf' log line; the pictures of 113504 show a cobbled courtyard with dark doorways in the north range, but a picture cannot show whether every drawn door has its leaf record (it failed once before).

Look at: the capture log of 113504, 1919 and 7990 for 'DoorLeafDispatch ... has no baked leaf', and a close eye-level look at a door in 1919 and 7990 (no pictures of those rooms)

Pictures:

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: record 11-25: doors census a_door_no_leaf 0; LegendHomeWay rule; verifications 'unsure'
