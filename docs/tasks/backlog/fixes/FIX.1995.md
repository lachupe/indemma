---
id: "FIX.1995"
kind: "fix"
status: "done"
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
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
