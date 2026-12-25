---
id: "FEAT.408"
kind: "feature"
status: "done"
priority: "P2"
area: "hud/style"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.408 — Room panel and top-left HUD: a modern look, from mock-up directions the user picks
## Goal and scope

The user, 2026-11-29: "File a ticket for modern look. We had a discussion once, I recall." The earlier discussion is the
Fable UI/UX review of 2026-11-12 and the style guide it produced: `docs/current/ui-style.md`, with its standing choices
"a muted, Tolkien-like look; readability over atmosphere", no play-mode tooltips (ADR 0115) and no window over the room
panel (ADR 0016). Review: `storage-notes/reviews/fable-ui-ux-2026-11-12.md`, section 1.3.

The review's findings on the room panel and the top-left HUD:
- the three icons after the room number are about 12 px, dim and unlabelled;
- "Trade" is a bare word with no button look;
- the portrait is an empty grey silhouette, the largest element of the HUD;
- the mana and moves bars carry no number;
- the level floats with no label.

Since then the panel grew: the full description (FIX.625) and the Drawn and Missing lines in developer mode.

Steps:
1. Fresh pictures of the panel and the top-left group at night, in bright day (FIX.457) and at 1920x1080.
2. Two or three mock-up directions inside the style guide's palette and type scale. Pictures, not code. The user picks one.
3. Build the chosen one. It updates ui-style.md, with an ADR if a rule there changes.

## Acceptance

- The user picked a direction from the mock-ups, and the built panel matches it in the pictures.
- The style guide's rules hold: palette tokens only, the type scale, 24 px targets, no tooltips in play.

## Validation

Off-screen pictures at night and in day, at both sizes; the HUD smokes; quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-29 (above). Overlaps FIX.457 (text on bright ground) and FIX.489's one kept ground.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
