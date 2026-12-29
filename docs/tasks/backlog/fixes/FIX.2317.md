---
id: "FIX.2317"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"scenario": "Fountain Square 8006 shows water and a soft glow from a central clear crystal."}
topic_plan: "self"
fast_check: "tests/test_fountain_water.py"
deep_check: "Check the fountain in the square and from the courtyard."
review: {"reviewer": "ulmocheck", "model": "Codex", "day": "2026-12-29", "sha": "e198203bbb22", "verdict": "land", "check": ["test_fountain_water.py", "meshy_looks_smoke"], "source": "storage/topics/rv-outdoor-28/ulmo-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
stage: "handed-over"
branch: "fix/rv-ulmo-map-29"
worktree: "mume3d-rv-ulmo-map-29"
stage_note: "Reviewed tree 358fa99632 combines 9345926161 with the two corrected lint names and Long Tunnel on 7a0509cf91. Landing gate for e198203bbb supersedes the earlier candidate."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rv-ulmo-map-29", "branch": "fix/rv-ulmo-map-29", "started": "2026-12-29T13:05:57Z"}
---

# FIX.2317 — Restore the water and soft crystal glow to Ulmo's fountain in Rivendell
## Goal and scope

User on 29 December 2026 in House kit Rivendell — “Keep going, please. Have the workers fix the remaining issues, including the shrine in Lorien. And show me the Rivendell walk once the bake lands.”

## Acceptance

- Rivendell Fountain Square 8006 shows water beneath Ulmo and a clear crystal with a soft radiance.
- Preserve the copper statue and the other fountain variants.

## Validation

Run tests/test_fountain_water.py. Check the installed fountain from the courtyard and the square.

## Decisions and evidence

See storage/topics/rv-outdoor-28/elven-review.md and the room description. Keep the existing map and exits.

## Independent review 2026-12-29 · 9345926161a0 · ulmocheck

- reviewer: ulmocheck
- model: Codex
- day: 2026-12-29
- sha: 9345926161a0
- verdict: land
- check: test_fountain_water.py, meshy_looks_smoke
- source: storage/topics/rv-outdoor-28/ulmo-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-29 · e198203bbb22 · ulmocheck

- reviewer: ulmocheck
- model: Codex
- day: 2026-12-29
- sha: e198203bbb22
- verdict: land
- check: test_fountain_water.py, meshy_looks_smoke
- source: storage/topics/rv-outdoor-28/ulmo-review.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Gate replacement 2026-12-29

User approved “Yes, replace the obsolete gate”. Stopped rv-ulmo-gate29 at 9345926161 after inherited lint failures. Only rv-ulmo-map-gate29 on e198203bbb with the corrected base is the landing candidate. rv-ulmo-handoff29 verifies the exact tip and gate before requesting landing.

## Coordinator acceptance 2026-12-29

82b15726ac7a accepts e198203bbb into the wide landing. No repeat or merge on this branch. 52 Python modules green, 8/9 engine checks passed, meshy_looks_smoke 625 checks including emission and waterline. Sole props_smoke failure hanging shackles 118890 covered by FIX.2232 at 01eca710ec already in integration. Check actual shots after bake.
