---
id: "BAKE.140"
kind: "bake"
status: "open"
priority: "P1"
area: "fix"
renamed_from: ["FIX.1109"]
owner: "unassigned"
---

# BAKE.140 — pandora_match --all fails C2 for creaking-stream (15748687 e -> 953 reaches 1 room of 7); committed pandora_match.json hid it

## Goal and scope

Restore the full branch below A Creaking Bridge in the Pandora match so step 1m can regenerate its input successfully.

The [area definition](../../../../data/world/pandora_areas.json) owns the scope of the match. The [matcher](../../../../bake/inputs/pandora_match.py) uses the shared `exit.is_exit` rule to build the room graph.

## Acceptance

- `python3 -m bake.inputs.pandora_match --all` exits 0 and generates `data/world/pandora_match.json` with C1 and C2 passing.
- The mask reaches the hut through the connected rooms below the bridge. A synthetic traversal test covers crossing room area labels, following door and climb exits, and excluding the entrance room.
- Every other area passes with the same report entry.

## Validation

- `python3 -m bake.inputs.pandora_match --all` exited 0. The output reports seven rooms at 100.0% high or medium with anchors OK. The JSON confirms seven high-confidence matches and C2 passing through the east exit to the hut.
- `python3 -m unittest -v tests.test_ledge_trail tests.test_terrain_facts_readings tests.test_pandora_match tests.test_room_keys` passed all 41 tests. An existing terrain-facts test emitted an unclosed-file `ResourceWarning`.

Named checks: tests/test_pandora_match.py asserts that the mask crosses room area labels, follows door and climb exits and excludes the entrance, on a synthetic traversal.

## Decisions and evidence

All seven rooms in the [current map](../../../../data/map/rooms/008.txt) carry the area label `the Misty Mountains`. The old `stop.areas` filter only admitted rooms with an empty label. The matcher seeded the Mountain River directly from C1 and then rejected its west neighbor on the first traversal step.

The bridge's down exit reaches the river, and the landing's east exit reaches the hut. Walking the map graph from the river with the bridge excluded reaches exactly the seven rooms described. A Creaking Bridge is their sole connection to the rest of the map, so the area can use its existing entrance as the boundary. Removing the obsolete label filter lets the existing traversal reach C2.

## Handoff / resume

Updated 2026-12-12 CET. The area definition, generated match report, synthetic test, and this record are uncommitted on `fix/codex-1109` at base `1e5f1da4b8`.

The matcher and its Python import tests passed against the checked-in map seed. Verification was Python-only. The full step-folder bake remains to be verified during landing.

## Found 2026-12-12 (Bake split session)

`python3 -m bake.inputs.pandora_match --all` exits 1 on main: area creaking-stream (not draft), check C2 "the traversal does not reach this room" (from mume:15748687 e -> mume:953, A Landing into An Old Mountain Hut); the traversal reaches 1 room where the area note describes 7. The committed data/world/pandora_match.json holds the same failed C2: written by hand, exit code ignored. In the step-folder bake it is step 1m, which stops on it; fix the map, the area anchors or the traversal before the step-folders landing. No loosening, no draft flag.

## Current work 2026-12-15

The traversal fix in `a7152db7b4` reached all seven rooms. Applying the match broke the bridge height constraints, so `4b342b2b11` made the area a draft. The no-draft requirement remains open. Preserve HS.772 and HS.773 and verify the floor in 8507 before applying the area.

## Refresh 2026-12-22

The title is out of date: the traversal reaches all seven rooms since a7152db7b4. What is wrong today: the area creaking-stream is a draft (4b342b2b11, data/world/pandora_areas.json), because applying it broke the bridge heights HS.772 and HS.773 and the floor of 8507.
