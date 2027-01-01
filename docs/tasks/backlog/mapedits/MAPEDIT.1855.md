---
id: "MAPEDIT.1855"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "5724e939-fb62-4404-af33-ab577dee2748"
verification: {"visual": "13165 entryway torches/ceiling/split fresco+relief, 13167-13169 worn murals, and 13170 hall look verified after next bake"}
topic_plan: "self"
fast_check: "Targeted Python tests for readings.json and murals.json pass"
deep_check: "Independent diff review and post-bake visual check of 13165, 13167-13170"
implementers: ["5724e939-fb62-4404-af33-ab577dee2748"]
stage: "in-progress"
branch: "mapedit/eregion-hall-d46-0101"
worktree: "mume3d-d46-0101"
assignment: {"session": "5724e939-fb62-4404-af33-ab577dee2748", "name": "5724e939-fb62-4404-af33-ab577dee2748", "machine": "archalpha", "worktree": "mume3d-d46-0101", "branch": "mapedit/eregion-hall-d46-0101", "started": "2027-01-01T12:38:25Z"}
---

# MAPEDIT.1855 — Eregion D46 (13165-13171): entryway ceiling/torches/murals, hall wear flags, 13170 material evidence

## Request

Request: Scoped D46 Eregion edit for the next bake (points 2, 4, 6, 7 of `storage/topics/site-atlas-0101/D46-AUDIT.md`, per `storage/ered1228/review1231/design/atlas-wave1.md:19`).
Rooms / stable keys: `mm:13165` (A Dark Entryway), `mm:13167`–`mm:13169` (A Dark Hall), `mm:13170` (A Dark Hallway).
Expected result: `13165` gets 4.0 m ceiling rise, two wall-mounted dwarven torches on solid E/W walls with torch suppression, and split relief/fresco murals; `13167`–`13169` murals carry faded wear flags (`13169` stays elven); `13170` material evidence cites the room's static words instead of transient contents.

## Acceptance

- `13165` has `ceiling_rise: 4.0`, `suppress: ["torch"]`, and two wall-mounted `bmh_dwarven_torch_bracket` torches on solid east and west walls clear of every way.
- `13165` murals split `relief` (`cover: "band"`, `height: "eye_level"`, `sides: ["west"]`) and faded `fresco` (`cover: "large"`, `height: "upper"`, `sides: ["east"]`) without both covering all walls.
- `13167`, `13168`, and `13169` murals carry `"faded": true`; `13169` stays `culture: "elven"`, `picture: "noldor-frieze"`.
- `13170` material evidence in `data/overlays/readings_materials.json` cites the room's static words instead of transient contents.

## Validation

Capture rooms: 13165, 13167, 13168, 13169, 13170
Targeted Python tests covering `data/overlays/readings.json`, `data/props/murals.json`, and `data/overlays/readings_materials.json` pass.

## Edit and acceptance

Batch / shared handoff: House Kit New (next bake)
Fact and owner: `data/overlays/readings.json`, `data/props/murals.json`, `data/overlays/readings_materials.json`
Undo: revert branch `mapedit/eregion-hall-d46-0101`

## Result and handoff

Branch / SHA / dirty paths: `mapedit/eregion-hall-d46-0101`
Status / next action / blockers: in progress; awaiting House Kit New diff review.
