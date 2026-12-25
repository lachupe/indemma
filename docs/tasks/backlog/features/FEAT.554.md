---
id: "FEAT.554"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.554 — The launcher updates itself first, then installs the rest with its new code
## Goal and scope

The user, 2026-12-06: "Shouldn't the launcher first update itself and then the rest? What if some update error is being
fixed?" Today the running launcher plans every changed entry, fetches all of them with its own code, switches them in
and only then restarts into the new copy (src/runtime/launcher/launcher_plan.gd `restart`,
launcher_installer.gd). A fix to the install code in a new launcher so never helps the install that brings it.

Wanted: when the remote release changes a running-program entry (the launcher pack or this platform's engine,
`LauncherPlan.is_running_program`), the first run fetches, checks and switches only those entries, writes an installed
manifest that still names the old versions of everything else, and restarts; the new launcher then plans and installs
the rest with its own code. Owned paths: src/runtime/launcher/, tests/launcher_install_smoke.gd.

Fact and owner: the launcher's install order (owner src/runtime/launcher/launcher_plan.gd); new row if the registry has none.

## Acceptance

- A release that changes the launcher and other packs: run 1 fetches only the engine and launcher entries and restarts;
  run 2 (the new launcher) fetches the rest. A release that changes no running-program entry installs in one run.
- An interrupted run 1 or 2 resumes as today (journal, .part files); Go back and rollback protection hold; a partly
  installed release is never started as the game.
- Launchers before this change (v0.0.1, v0.1.0) still install releases made after it in one run, as today.

## Validation

tests/launcher_install_smoke.gd: a two-step release (old launcher, new launcher, rest); tools/quick_gate.sh. Then a
local release served on 127.0.0.1 (INDEMMA_LAUNCHER_TEST_HTTP=1) installed by the previous release's launcher.

## Decisions and evidence

The user chose (2026-12-06) to ship it in v0.2.0, not in v0.1.0: launchers already published cannot learn it, so it
first protects the update after v0.2.0.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: design the two-step plan in launcher_plan.gd
Blockers / unverified: none

## Refresh 2026-12-22

It was meant for v0.2.0 and is in no release up to the tag v0.3.0. Every release without it leaves one more launcher that cannot update itself first. No code yet.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
