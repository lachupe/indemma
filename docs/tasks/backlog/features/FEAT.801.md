---
id: "FEAT.801"
kind: "feature"
status: "open"
priority: "P2"
area: "ui"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.801 — Quick Who dialog (HUD button, click player to tell or whois) and whois display
## Goal and scope

Request: the user, 2026-12-26 (exact words): "Add tickets to add quick reading of who. button somewhere which shows quick dialog, where you can click on a name and tell or do a \"whois\". We also need to show whois somehow. also in same ticket"

Outcome: two parts shipped together under this ticket, splitting out and covering the `who`/`whois` UI from `FEAT.489` (*Small MUME views: who and where list, MUME's change settings page, achievements and quests*, part 1):
1. **Quick `who` dialog & HUD button:** a button on the HUD opening a compact quick dialog populated via a quiet `who` read (`who` is already in MMapper's quiet capture table), listing online players with click actions per name to **Tell** (opens the tell prompt addressed to that player) or **Whois** (runs a quiet `whois <name>`).
2. **`whois` display (same ticket):** structured UI display for `whois <name>` output (e.g., a detail pane/card inside or beside the Who dialog, also shown when `whois <name>` is invoked directly) backed by a proper `mumetext` `whois` block parser so word-spelled ages, height/weight, fellowship/bio, reroll/reset lines, and wrapped continuations render cleanly in the UI instead of leaking into the Log.

Exclusions: `where` list, MUME's `change` settings tab, achievements/quests, and beep stay in `FEAT.489`.
Depends on: none (`who` quiet capture already exists in MMapper; `whois` quiet/block parser belongs in `indemma-libs` `mumetext`).
Constraints: nothing is sent without a click; keep `whois` output out of the Log once parsed.

Fact and owner: to assign when scoping the implementation (`tools/facts.py who`).

## Acceptance

- A HUD button opens a quick Who dialog populated via quiet `who` read.
- Clicking a player name offers **Tell** (opens tell prompt targeting that player) and **Whois** (runs quiet `whois <name>`).
- `whois <name>` output renders cleanly in a structured UI view (word-spelled ages, height/weight, fellowship/bio, reroll/reset lines, wrapped continuations) whether triggered from the Who dialog or typed directly, and stays out of the Log.

## Validation

- Godot smoke covering the Who dialog button/list, Tell/Whois click actions, and structured `whois` display.
- `mumetext` parser unit test covering real `whois` samples (including word-spelled ages, height/weight, reroll/reset, fellowship/bio, wrapped lines).
- `tools/quick_gate.sh --landing` and user look at the HUD button and dialog.

## Decisions and evidence

- 2026-12-26: user requested this ticket during the log/gag proofreading review after Dec 2026 live captures showed `whois` leaks (16 brittle `d.ok.whois_*` templates missing word-spelled ages like `eleventy-eight years...`, height/weight, `full reroll now`, `an age reset now`, fellowship/bio, and wrapped lines).
- Related ticket: `FEAT.489` (*Small MUME views: who and where list, MUME's change settings page, achievements and quests*, part 1).

## Handoff / resume

Updated: 2026-12-26 CET
Commit: none
Implemented: nothing
Validation: none
Next action: design HUD button placement + dialog layout and build quiet `who`/`whois` UI
Blockers / unverified: none
