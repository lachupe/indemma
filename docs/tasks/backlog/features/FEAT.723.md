---
id: "FEAT.723"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "see the ticket's acceptance"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "see the ticket"
deep_check: "the Shaders track's laptop batch"
worker_size: "medium"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "0fd64ccbf507 2026-12-22"
landed_work: "0fd64ccbf507"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.723 — Retire volumetric clouds: the flat sky stays, a stored volumetric choice reads as flat
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader" to the Shaders track: "Are volumetric clouds even working? I didn't like the way they looked. Lets disable and retire volumentric clouds for now."
Outcome: volumetric clouds are gone from the game: sky_volumetric.gdshader, the VOLUMETRIC_CLOUDS code, the 3D detail texture
(SkyDome.detail()), the Graphics row's choice, the feature group (FeatureGroups CLOUDS_VOLUMETRIC), the Full preset's word, the
held kinds, tests, probes and docs. A stored "volumetric" setting reads as flat without an error or a warning to the player. The flat
sky stays exactly as it is (same pictures).
Depends on: PERF.126 (it declares both sky shaders and regenerates the held set: start from its tip or after it lands).
Constraints: ADR 0478 (features and the held set); the decision is recorded in a new ADR that retires FEAT.378's feature.
Close FEAT.378 as retired by the user. Tell the session "Graphics" (the Graphics row is theirs).

Fact and owner: `tools/facts.py who sky_clouds` (GraphicsSettings, FeatureGroups, SkyDome).

## Acceptance

- No file, setting, group, kind, test or doc names volumetric clouds; `rg -i volumetric` over src/, tools/, tests/, data/ finds none
  of them.
- A settings file holding the old volumetric word loads as flat, tested.
- The flat sky draws the same pictures (pixel difference of one sky view before and after).

## Validation

Fast: graphics settings tests, warm_pick_smoke, warm_kinds_smoke, sky tests (find them). Deep: one sky picture before and after,
with the next laptop batch.

## Decisions and evidence

- 2026-12-22: retired by the user (words above). Filed by the Shaders track.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
