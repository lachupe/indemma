---
id: "FIX.1995"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["FEAT.633"]
verification: {"scenario": "From 7998 and 8036 see one curved off-white span with bare edges. Walk it both ways and check both landings and clearance above water."}
topic_plan: "self"
fast_check: "tests/bridge_arch_smoke.gd and tests/bridge_placeholders_smoke.gd"
deep_check: "tests/bridge_deck_crowd_smoke.gd, tests/cave_mouths_smoke.gd and bank and river walks at 7998, 8035, 8036 and 7988"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "01a2b505-3435-7992-a78a-561636ce974b", "House Kit span"]
landed: "93f89a99b697 2026-12-27"
landed_work: "af5d8bb0daf0"
stage: "live"
stage_note: "Missing to close: an independent review; through FEAT.633: camera unclear: the text of FEAT.633 names FIX.1174, FIX.1172, MAPEDIT.1450; say whose request it is with task_index.py set FEAT.633 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 planned: scenario \u00b7 From 7998 and 8036 see one curved off-white span with bare edges. Walk it both ways and check both landings and clearance above water."
---

# FIX.1995 — Rivendell’s Bruinen crossing 8035 loses its pale stone and single arch

## Goal and scope

User, 27 December 2026: “The bridge is also missing? Current one is plain stone bridge. I thought we rendered some new bridges.” Working identification from the description. On main 7f21d64c93 and prep 6ac39195ab, 8035 has bridge:marble in readings but stone_bare wins in PropLooks.catalogue_look. The placeholder is grey and the local height data gives no deck arch. Restore the off-white single span without rail or kerb. Keep the carved bridge at 105228, the covered bridge at 111186 and the miniature distinct. Compare from the bank and river. Audit at <storage>/topics/feat-633/intake-1227/bridges.md.

## Acceptance

- Check the walking surface against the visual arch at both banks and the crown.
- A single pale arch spans the Bruinen, without a rail or kerb. Preserve the walking line and clearance.

## Validation

Compare bank views from 7998 and 8036, view from the water, and walk across both ways.

## Handoff / resume

Static diagnosis only. Verify against the installed bake.
