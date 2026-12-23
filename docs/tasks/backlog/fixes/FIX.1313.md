---
id: "FIX.1313"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"test": "An entrance change shows in the room print, and prints of different formats give no word"}
topic_plan: "self"
fast_check: "tests/test_room_changes.py and tests/room_entrances_smoke.gd"
deep_check: "10037 printed before and after FIX.1000 differs; two runs are byte-equal"
landed: "43dd80cfeb61 2026-12-22"
landed_work: "1565c3f21482"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_room_changes.py", "room_entrances_smoke"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "43dd80cfeb61 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1313 — Room prints miss PortalIcon and way geometry drawn by a room's local space: tools/room_fingerprint.gd walks only the MapRoomView, so a rim or entrance change (FIX.1000 at 10037) prints unchanged and is sent back
## Goal and scope

Request: "tools/room_fingerprint.gd prints only a room's MapRoomView, so entrance and rim geometry drawn under the room's LocalSpaceRoot never shows, and a real visible change is reported unchanged and sent back" (FIX.1000 at 10037).
Outcome: a room's print also carries the space roots and side doors a window draws for it (icons, shaft rims, stair heads, cave mouths, hatches), built by one shared builder (tools/lib/space_roots.gd) that tools/space_dump.gd --nodes and tools/entrance_position_census.gd also use. The print file carries `_format`; two prints of different formats give no word (never "changed"). Excludes: the window's own code, bake, any product file.
Depends on: none.
Constraints: adviser 2026-12-21: frame_of(room); one rule (the window's own SpaceRead.spaces_held_by index) for every room, inside a space too; no facts.json row.

Fact and owner: none (a tool's coverage is not a product fact).

## Acceptance

- room_prints.sh 10037 on a2508980ca against 05ce5f4bd3 differs and names the entrance of space:upon-a-mossy-rock.
- Two runs of the same print are byte-equal, also with --reverse.
- tools/space_dump.gd --nodes output is byte-equal to the output of main before this change.
- A window standing in a portal room, a side-door room and a room inside a space holds every root SpaceRoots.wanted() names (tests/room_entrances_smoke.gd).
- Prints of two formats judge nothing: room_changes.judge/judge_tied return no word, a landed word is never "changed" across formats (tests/test_room_changes.py).
- Cost: ms per room reported by the print's own summary line.

## Validation

Fast: python3 -m unittest tests.test_room_changes. Deep: tests/room_entrances_smoke.gd (map tier), then the Godot proof commands in the handoff note. The package that lands this gives no word to any ticket with rooms: those go by pictures.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence 2026-12-20

tools/room_fingerprint.gd --rooms builds a room as MapWindow.make_room() does (build_map_room, RoomMaterials, MapProps, BridgeAbutment, mark_rock) and walk()s only that MapRoomView. A local space's front icon (PortalIcon, built by LocalSpaceRoot.add_icon(), PortalIcon.build_shaft_rim/build_stair_head/CaveMouth/hatches) hangs under the window's LocalSpaceRoot, not under the room, so the print never sees it; tools/space_dump.gd --nodes walks LocalSpaceRoots but only for its discovery fixture. Measured on the test machine (2026-12-20, detached worktrees, <storage>/fix1000-unchanged/): room_fingerprint --rooms=10037 on a2508980ca (before the FIX.1000 merge) and 05ce5f4bd3 (after) gives byte-identical files. The same LocalSpaceRoots built with configure()+follow() as space_dump --nodes does differ for 7 of 62 spaces entered upward, among them space:upon-a-mossy-rock (front 10037 up): before Portal_shaft/Landing (3.4 m box at 4.4 m) + RockFace (1.8 x 4.4 x 0.98), after one RockFace rock mass 4.8 x 4.8 x 4.5. Also changed: rocky-ledge 111584, a-space-in-the-old-forest-road-2 107530, on-the-branches-of-the-tree 21382, top-of-a-webbed-tree 6109, upon-the-branches-of-fir-trees 110881. Fix direction: the print of a room also walks every LocalSpaceRoot whose Portal or main way starts in that room (layout.portals_from(room), front_way), and side doors held by the room, built as the window draws them; tools/room_prints.sh then catches entrance and rim changes. Until then a ticket whose change is a space's icon needs a picture verdict, not the print.

## Handoff 2026-12-21

Branch fix/1313-room-prints-1221 @ b0c1195573 pushed. Ran: tests.test_room_changes, test_tied_feed, test_gate_syntax, test_tools_conventions, test_file_sizes, test_uid_check, test_core_wrapper_names (all OK). Waits for Godot: tests/room_entrances_smoke.gd; tools/room_prints.sh 10037 on a2508980ca vs 05ce5f4bd3 (differs, names space:upon-a-mossy-rock); two equal runs and --reverse; space_dump --nodes equal to main's; ms per room from the print's summary line. The landing package gives no word to tickets with rooms (format change).

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_room_changes.py, room_entrances_smoke
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
