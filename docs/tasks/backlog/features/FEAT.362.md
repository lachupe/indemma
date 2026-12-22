---
id: "FEAT.362"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-28"
---

# FEAT.362 — Review the client input system (keys window, #do actions, door and target variables) against its original design
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

Closed as covered (the user, 2026-11-28, asked by the UI fixes session: "Close it as covered"). The review this ticket
asked for became the client-language spec (docs/tasks/client-language/spec.md, the user's words of 2026-11-27, with
WebCockpit studied as the reference); each item found in the live try went to a ticket:
- `#do <id>` and unlisted action ids: gone, every key a binding to a plain command, `#help GROUP` lists the client's
  commands (FEAT.365, landed de374d937).
- Per-direction door commands (lock, unlock, pick, bash) and `$door` for a secret door in a fixed direction: FEAT.369
  (`#door [DIR] COMMAND`, `$map.door.<dir>` by Discovery mode).
- Press… and the context picker greyed on tabs that take no key: FEAT.367 (the keys window laid out on one list).
- The ghost explained nowhere a player sees: added to FEAT.367's help foot.

## Handoff / resume

Updated: 2026-11-28
Implemented: nothing here; superseded by FEAT.365 (landed), FEAT.367, FEAT.369.
Next action: none
Blockers / unverified: none

## Request

The user, 2026-11-26, after trying to bind F5/F6 and a pick on a secret door: "we need to review the bindings, aliases and the rest of the things in built in client, it seems. Somewhere there went quite a bit off the original design plan".

## Found during that live try (start here)

- Keys window: Press… and the context picker show greyed out on tabs that take no key (Aliases, Variables, Buttons, Mouse and more): read as broken (FIX.658 note).
- A binding's command is sent to MUME unless it starts with `#`; client actions need `#do <id>`. Nothing in the window says so or lists the action ids (ghost.north, door.open.north, bash ...).
- Door actions exist only for open/close (door.open[.dir], door.close[.dir]) sending `open exit <dir>`; no lock/unlock/pick/bash per direction.
- `$door` fills the picked door, else the room's door, else the one faced; there is no per-direction form (`$door.north`) for a secret door in a fixed direction; unclear whether the filled word carries the direction.
- The ghost (Alt + WASDQE: the eyes leave the body) is not explained anywhere the player sees.

## Goal

1. Find the original design (docs/current/hud-and-input.md, ADRs on keys/aliases/buttons, older FEAT tickets) and list where the built client differs.
2. A short proposal per difference (keep / change / drop), for the user's choice, one question at a time.
3. Only then code, as separate small tickets.

Links: FIX.658.

## Reference client (the user, 2026-11-26)

mumecockpit: a new, popular web client for MUME, sources on GitHub. Study how it does bindings, aliases, variables, buttons, door handling (named and secret doors per direction) and its UI for them; take ideas, not code, unless its licence allows and the user agrees. Compare it with our design in step 1 and say per item which way is better.
