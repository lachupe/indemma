---
id: "FIX.2219"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2ba4d-b192-75e2-bff2-b749acf4a276"
verification: {"visual": "The columns meet the transverse rib centres in the same upward view."}
topic_plan: "self"
fast_check: "dwarven_hall_smoke"
deep_check: "Inspect Dum Khazdul upward and across both bays for aligned capitals, clear aisles and no gaps"
review: {"reviewer": "codex-rib-final", "model": "Codex high", "day": "2026-12-28", "sha": "45f4cf83b6f8", "verdict": "land", "check": ["dwarven_hall_smoke", "ceiling_halls_smoke"], "source": "storage/ered1228/rib-review2.md and rib-review1.md. Final 45f4cf83b6 covers generated seats, play scales and interrupted vaults.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
stage: "handed-over"
branch: "fix/dwarf-ribs-1228"
worktree: "mume3d-dwarf-sites-1228"
assignment: {"session": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "name": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "machine": "archalpha", "worktree": "mume3d-dwarf-sites-1228", "branch": "fix/dwarf-ribs-1228", "started": "2026-12-28T19:49:12Z"}
---

# FIX.2219 — Seat dwarven hall ribs directly on substantial column capitals
## Goal and scope

The user on the last overhead capture, 2026-12-28

> One general remark, last screenshot - we should align the columns and this ceiling blocks, columns should should be placed under the ceiling supports, this lines from left to right on the screenshot. Massive to massive, like your rendered images show

Follow FIX.2215 in the shared fitted kit. See storage/ered1228/vault2/vault-up.png.

## Acceptance

- Centre fitted columns beneath transverse ribs with broad shafts and stepped stone capitals in bearing contact.
- Preserve clear routes, prop clearance and the through-vault. Exclude Moria. Check both orientations.

## Validation

Capture rooms: 97325, 97326

## Independent review 2026-12-28 · 45f4cf83b6f8 · codex-rib-final

- reviewer: codex-rib-final
- model: Codex high
- day: 2026-12-28
- sha: 45f4cf83b6f8
- verdict: land
- check: dwarven_hall_smoke, ceiling_halls_smoke
- source: storage/ered1228/rib-review2.md and rib-review1.md. Final 45f4cf83b6 covers generated seats, play scales and interrupted vaults.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## View check and validation

At 45f4cf83b6, 10/10 gate passed, 263 dwarven_hall_smoke checks. Verified 97325 west and up and 97326 east. Each pair meets its rib at stepped capitals. Ribs follow final column seats to keep the aisles and fixed items in place. See storage/ered1228/ribs and vault2 for comparison. Check separate east ramp opening after shared bake.
