---
id: "FIX.700"
kind: "fix"
status: "done"
priority: "P1"
area: "hud/log"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.700 — Raw [hlpulse ...] markup shows in the Log around a highlighted line that spans two lines
## Goal and scope

The user, 2026-11-29, with a picture of the Log:

    [hlpulse at=2682399 color=#93b77a]The innkeeper tells you
    'It will cost you 19 copper pennies per day.'
    [/hlpulse]

A level-2 Highlight wraps its line in `[hlpulse at=MS color=..]...[/hlpulse]` (highlight_style.gd:58). The Log's label
installs the HighlightPulse effect (console_panel.gd:191), so a whole tag should render as a glow.

Here the highlighted text spans two MUME lines. The tags show raw, which most likely means the opening and the closing
tag reached the label in separate appends, so neither is matched. Possible causes: the Log splitting an entry at "\n",
or the line assembly joining two lines after the tag was added. Find which, then wrap each output line on its own, or
apply the style after the lines are joined, so a tag never spans an append. Check that the Comms and Transcript views
either install the effect or get the text without the tag.

## Acceptance

- A level-2 highlight over a two-line message shows as a glow with no raw markup, in every view it reaches.
- A smoke feeds a two-line highlighted message and checks that no `[hlpulse` text is visible.

## Validation

highlight smokes, the console smoke, quick_gate. No bake.

## Decisions and evidence

- The user's picture, 2026-11-29 (above).

## Handoff / resume

Updated: 2026-11-29 (Europe/Riga)
Commit: fix/user-rules-guard
Implemented: the tags were whole (one append), but the HighlightPulse effect was installed on the Log tab's label only.
The split's live part (shown while the Log is read back) and the Comms tab (a highlighted tell goes there too) had no
`hlpulse` effect, so they printed the tag as text. ConsolePanel._init now installs it on every tab's label and on the
live part.
Validation: highlight_smoke gains a two-line highlighted tell in Comms, the Log and the split's live part, none
showing raw tags (fails without the fix, as in the user's picture); quick_gate.
Next action: none
Blockers / unverified: none
