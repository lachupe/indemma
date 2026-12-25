---
id: "BAKE.188"
kind: "bake"
status: "superseded"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
closed: "2026-12-25"
superseded_by: "FEAT.750"
---

# BAKE.188 — Run bakes and tests in one pinned Docker image (parked: plan made, not started)
## Goal and scope

Request: the user, 2026-12-24 (session "Rented server maintenance"): "Arch is also not frozen in time, i regularly update it. We need
this docker container for baking and development even on my machine." Then: "Put your research into a ticket. This actually
makes things more complicated now."
Outcome: bakes and tests run in one pinned image on arch, the laptop and a rented machine; the host stays Arch. Not started;
parked until the user takes it up.

## Decisions and evidence

- Full plan (proposal, checked against code only in part; nothing built or run): [docs/plan/docker-image.md](../../../plan/docker-image.md):
  image layers, mounts, every bake step's input and output, stages with checks, open decisions D1-D14, data flow diagram.
- Rented bake of bf1b677627 against arch: 59 of 78 release outputs identical, 19 differ, the differences looked at tiny
  (storage/rented/bake-compare-1223/FINDINGS.md). BLAS as the cause is an inference, not proven.
- Worth doing even without Docker: a step's "interpreter" record holds only the Python and numpy versions
  (bake/shared/manifest.py `versions()`), so an update of BLAS, glibc or zlib can change bake bytes with no step rerunning.
- Cost: one full rebake and a new world pack for players; bwrap needs extra options inside Docker; NVIDIA container toolkit
  is not installed on arch.
- First check if taken up: the land step alone in the image on arch and on the rented machine, compared byte for byte.

## Handoff / resume

Next action: none until the user asks.
Blockers / unverified: everything marked [unverified] in the plan.

## Superseded 2026-12-25 by FEAT.750

same request; merged on the user's word of 2026-12-25
