---
id: "FEAT.524"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Skills and animations"
stage: "in-progress"
branch: "feat/skill-acts-524-1222"
worktree: "mume3d-skills"
stage_note: "User 2026-12-22: study, propose, implement skills, delayed actions and their sounds. Takes the skill lines of FEAT.100 along."
assignment: {"session": "ae0e3d25-ef31-54c6-bf2b-b4aa34197f10", "name": "Skills and animations", "machine": "archalpha", "worktree": "mume3d-skills", "branch": "feat/skill-acts-524-1222", "started": "2026-12-22T01:53:40Z"}
---

# FEAT.524 — Skills through animation-library clips, and stealth
## Goal and scope

Bash, backstab, sneak, search, flush, hide and the other delayed skills play their **own clips**, started at
  the game line that starts them and ended at the line that ends them. **No cast ring for skills.**

Kind and size: FEAT, continuing FEAT.100/FEAT.99. Size: medium.

Scope:
  wire the library categories to the FEAT.522 events: `bash` (`ual2:Shield_Dash`, `m2m_human_mocap:Kick_Breach`),
  `backstab` (`ual1:Crouch_Idle` start, `ual2:Sword_Dash` finish), `sneak` (Walk_Stealth, Crouch_Fwd, Run_Stealth),
  `hide` (Crouch_Idle), search/bandage/pick through the `delayed` kneeling stand-ins; **missing clips are reported, not
  invented**: flush (stand-in only), track (stand-in crouch only), the backstab victim's reaction (Meshy
  Shot_in_the_Back_and_Fall, a listed gap), lockpicking at a door. Optional small props and puffs on top of a clip.
  Hidden player's own translucency; others' sneak walk crouched and faded.

The user's words: "cast ring? I thought cast would glow at this hand concentrating, the glow would be up there in
  the hand. all mentioned skills should not get a cast ring, they actually may have their animations. We just need to
  trigger them properly and in time. I think in our animation library we have animations for sneaking, backstab, bash,
  may be something fitting for searching & flushing. Not sure about track."

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- no ring is created for any skill; each skill's clip starts on its start event and stops on its finish
  or fail event (and on the waiting flag for the player); a skill without a library clip is listed in the ticket's
  report with its stand-in; no new Meshy clips are bought without the user's word.

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.524).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: FEAT.522 (events), FEAT.520 not needed. Partly possible earlier for the player's own bash/backstab/sneak.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none yet (record only)
Implemented: nothing; ticket written from the study.
Validation: none yet
Next action: pick up when its dependencies allow.
Blockers / unverified: none

## Refresh 2026-12-22

Ready: its dependency FEAT.522 is done (159a7eb931, 2026-12-10).
