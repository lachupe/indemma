---
id: "MAPEDIT.1835"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "11514 north shows the painted house, 11524 south the burned ruin, no seam from above"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_burned_back tests.test_street_plots"
deep_check: "game run and pictures of 11514, 11524 and from above"
track: "House kit"
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
landed: "349d308a1a9a 2027-01-01"
stage: "live"
stage_note: "Missing to close: an independent review; camera unclear: the text of MAPEDIT.1835 names MAPEDIT.1510; say whose request it is with task_index.py set MAPEDIT.1835 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it)"
---

# MAPEDIT.1835 — Tharbad 11514 north and 11524 south: painted front, burned-out back

## Request

Request: the user, 2026-12-31, on the house at 11514 north, asked "Which do you want?": "1. Both (recommended): keep the painted front towards Main Street and make the back burned out towards the dark alley. That fits both texts, but the burned back has to be built first."
Rooms / stable keys: 11514 Main Street (mume:7826068), 11524 The Black Moon Street; one plot between them. The house itself comes from MAPEDIT.1510.
Expected result: from 11514 the painted, well kept house ("The houses are fairly well kept here and the walls have been freshly painted"); from 11524 a burned-out ruin ("South of here you see some burned down ruins").

## Acceptance

- From 11514 the front looks as before and nothing of the fire shows above it.
- From 11524 no painted wall shows; soot walls, uneven wall tops, charred beams, rubble at the foot.
- The plot stays closed: no way through the ruin, no gap at either end, nothing on the floor of the alley.
- From above no open seam between the two halves.

## Validation

- tests/test_burned_back.py: both faces, closed plot, piece and triangle count within the other designs.
- Visual: 11514 north, 11524 south, one view from above, both ends from 11513, 11515 and 11525.

Capture rooms: 11514, 11524, 11513, 11515, 11525

## Edit and acceptance

Fact and owner: planned houses are data/house_kit/street_plots.json; the design is `painted_house_burned_back` of tools/house_lab/burned_back.py, usable on any street plot.
Edit: the plot of 11514 north takes that design instead of the painted house.
How the halves meet: inside the house, a third of the way from the back. A soot cross wall with a gable reaches up to the roof, uneven tongues of the roof hang over it, side walls and rubble yard walls close both ends. The chimney moved 3 m forward.
Undo: set the design of that plot back to the one before.
Dependencies: holds fix/walls-tharbad-1231 (FIX.2470). No bake needed for the house.

## Result and handoff

Checks: Python tests and ruff only. No gate, no Godot run and no picture, by order.
Visual acceptance: not inspected.
Known: from further west on Main Street (11522, 11523) the painted side and the burned back can be seen together from the side.
Branch / SHA: feat/tharbad-burned-back-1231 @ a2bc90810e
Next action: pictures, review, gate.
