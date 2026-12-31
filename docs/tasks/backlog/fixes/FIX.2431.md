---
id: "FIX.2431"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["9e048af6701b227dae6806e7811365ef"]
verification: {"scenario": "Round 101331 no room hangs above the ground"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "Mapedit and small map fixes"]
landed: "336cabbc3997 2026-12-31"
landed_work: "336cabbc3997"
review: {"reviewer": "aabe538af1c0a36e9", "model": "opus", "day": "2026-12-30", "sha": "336cabbc3997", "verdict": "land", "check": ["instance_floors_smoke"], "source": "<storage>/topics/mapfix-1230/review-2431.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "336cabbc3997 2026-12-31"}
visual_proof: {"landed": "336cabbc3997 2026-12-31", "scope": "204e3162af645558d9911af8c259fe5f50e36eff011644ff3e2635f32c11ac30", "cameras": [], "pictures": ["<keep>/finds/after-pictures/FIX.2431/ddca1ee8a332803852a0dc9194c548dca7bf929f8c40b83269f1585c54cf5112-2026-12-31-own-camera.png"], "condition": null, "head": "cf91cbf3ad17567dfcf8eee134f8f8fe5f6df548", "reason": "yes: around room 101331 the walls and buildings now stand on green ground and path, and the deep brown drops of the player's picture are gone (FIX.2431/own-camera)"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Round 101331 no room hangs above the ground"
---

# FIX.2431 — Rivendell: rooms round the Path Bordered by Pine Trees hang in the air with no terrain under them
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> this rooms are flying, no terrain underneeth

Room 101331 (Path Bordered by Pine Trees), request 9e048af6701b227dae6806e7811365ef, picture `<keep>/finds/request-pictures/9e048af6701b227dae6806e7811365ef.webp`, camera `{"fov_degrees": 40, "heading_degrees": 242.7, "looking_down_degrees": 51.8, "position": [5895.4, 51.07, -268.22]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- Every outdoor or ground-floor room of `space:rivendell-2` near 101331 stands on terrain: no open air below its floor.
- The check covers all of Rivendell, not a list of rooms.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture shows the long boarded and walled rooms beside the path standing on brown earth walls above flat green ground lying far lower, with gaps between them.
- `data/overlays/layout_hand.json` puts 101331 at storey -2 by the Rivendell plan of 2026-12-24; the land under the rooms beside it did not follow. Which rooms exactly is to be read from the picture and its camera (request in this ticket).

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Cause 2026-12-30

The land is baked rightly (0 to 0.2 m under the path). The client digs it away: InstanceSurround.gather_end (src/runtime/world/instance_surround.gd) digs every legend home's claimed cell to the bare storey height (-9.2) though the home stands at 4.6 to 6.4; the pine path lies in the same cells, so 14 to 15.5 m open under 101330, 101331, 101333, 101334, 101336. Not the plan of 24 December. Cure: dig to the height the claiming space stands at; client only, no bake. 28 spaces stand off their storey: Rivendell 17, Bree 10, Valinor 1. Findings: <storage>/topics/mapfix-1230/rivendell-hang-2431.md

## Independent review 2026-12-30 · 336cabbc3997 · aabe538af1c0a36e9

- reviewer: aabe538af1c0a36e9
- model: opus
- day: 2026-12-30
- sha: 336cabbc3997
- verdict: land
- check: instance_floors_smoke
- source: <storage>/topics/mapfix-1230/review-2431.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.2431/ddca1ee8a332803852a0dc9194c548dca7bf929f8c40b83269f1585c54cf5112-2026-12-31-own-camera.png
