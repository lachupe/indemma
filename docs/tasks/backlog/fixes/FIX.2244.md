---
id: "FIX.2244"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Fit new Rivendell parts to the visible neighbours and vineyard fronts. Preserve openings, intended finishes and home privacy."}
topic_plan: "self"
fast_check: "wall_kits_smoke"
deep_check: "Inspect both approaches after bake"
---

# FIX.2244 — Replace legacy exterior panels around the Northern Last Homely Home
## Goal and scope

House kit chat, 29 December 2026. “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Fit new Rivendell parts to the visible neighbours and vineyard fronts. Preserve openings, intended finishes and home privacy.

## Acceptance

- Fit new Rivendell parts to the visible neighbours and vineyard fronts. Preserve openings, intended finishes and home privacy.

## Validation

Capture rooms: 105222, 110120, 110154, 101332, 101333, 101334
Run wall_kits_smoke. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> the housess all over the place still use OLD kits. I'd say make them ALL use new kit. We have the same problem as with all the buildings outside before. RETIRE ALL OLD KITS, i guess

## Handoff / resume

Initial implementation on fix/rv-faces-29.
