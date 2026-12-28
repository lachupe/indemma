---
id: "FEAT.853"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
fast_check: "Replay the acceptance example"
deep_check: "Check reconnects, missing events and character changes"
verification: {"scenario": "A confirmed increase shows +X xp once and fades without shifting or covering controls. Login, reconnect, character changes, repeated snapshots, TP alone and losses produce no gain."}
topic_plan: "docs/plan/player-statistics.md"
---

# FEAT.853 — Show the latest XP gain below the XP and TP bars
## Goal and scope

User on 2026-12-28 — “Write this down as track and tickets, this is not our main profile at the moment.”

Independent HUD proposal. Read CharVitals through the existing session path. Combine positive deltas within 500 ms, then replace the last label for a new burst. Hold two seconds and fade over three. Use the actual XP delta without inferring a kill. No new commands, storage or protocol layer. Check narrow layouts, open stat peek and held inputs. Deferred under FEAT.852. User proposal “Shall we may be add showing latest xp gain in the stat panel right below xp and tp panel? Small number +X xp and slowly fading away? Using their trick”

Depends on Independent.

## Acceptance

- A confirmed increase shows +X xp once and fades without shifting or covering controls. Login, reconnect, character changes, repeated snapshots, TP alone and losses produce no gain.

## Validation

Replay the scenario above with captured or synthetic events. Verify repeated updates and reset boundaries. Check visible controls at narrow and normal widths for HUD changes.

## Decisions and evidence

[Player statistics plan and source comparison](../../../plan/player-statistics.md). Details are proposed until pickup.

## Handoff / resume

Deferred 2026-12-28. No implementation or live verification yet.

## Approved standalone HUD change

User “Place mood (and i gues salertness) and spell casting on top of the panel, right below variables then. space them properly” and “Yes, do this a stand alone improvement. The rest goes into tickets”. Only this ticket active. Keep other statistics work deferred.
