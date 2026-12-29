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
stage: "handed-over"
branch: "fix/rv-ulmo-map-29"
worktree: "mume3d-rv-ulmo-29"
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-rv-ulmo-29", "branch": "fix/rv-ulmo-map-29", "started": "2026-12-29T13:05:57Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a"]
review: {"reviewer": "ulmocheck", "model": "Codex", "day": "2026-12-29", "sha": "e198203bbb22", "verdict": "land", "check": ["test_fountain_water.py", "meshy_looks_smoke"], "source": "storage/topics/rv-outdoor-28/ulmo-review.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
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
