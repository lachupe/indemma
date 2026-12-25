---
id: "FEAT.524"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "40e23593a32b 2026-12-23"
landed_work: "030d5665f738"
implementers: ["02a725fe-e164-4782-b5b4-03d9faa32d39", "Skills and animations"]
review: {"reviewer": "indemma-reviewer (fresh subagents)", "model": "claude-opus-5-6 to 40e23593a3, claude-sonnet for f1db403c06", "day": "2026-12-22", "sha": "f1db403c0624", "verdict": "land", "check": ["skill_acts_smoke"], "remaining": "the user's look at the skill animations in play is outstanding", "source": "feat524-review-fading.md in the side-session notes; the fix f1db403c06 read by a second reviewer; recorded again because the hand-over of the fading dropped the first record", "landed": "40e23593a32b 2026-12-23", "topic": {}, "recorded_by": "02a725fe-e164-4782-b5b4-03d9faa32d39"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## State at the move to the laptop, 2026-12-22

Library indemma-libs feat/skill-lines-100-1222 @ 30e8f763ca (pushed): 63 line checks pass on the tip; the full build and all 32 tests passed on 4a540f85b7, before the last two patterns. Client feat/skill-acts-524-1222 @ 3b0baa8bc5 (pushed), no bake needed. Reviewed once at 45d1eb0746; its 14 findings are fixed, the fixes are not reviewed. Green on an earlier tip (08:44): skill_acts (without the avoided checks), combat, friends_fight, room_chars, creature_entrances, spell_sounds; before it animation, spammed_moves_gait, combat_timing, skill_sounds, fx_player, scripts_compile. quick.sh is clean on the tip. Not run on the tip: skill_acts (new avoided_checks and two reworded checks), architecture (was red on private reach, reworded since), combat, scripts_compile, test_sound_catalogue, test_fact_owners in full (its one failure, the facts page, was fixed and rerun alone). Open: (1) the user, 2026-12-22: "In extreme rare case the damage of backstab is fully absorbed", "says something like \"X fails to backstab you.\" i think". No log has it; MUME says "X fails to pierce you." of an ordinary blow absorbed. Proposal: read "X fails to backstab you/Y." and "You fail to backstab Y." as failed/absorbed, drawn as the thrust landing with no wound. (2) The commits are named WIP: the last one needs the Changelog and Fixes trailers. (3) The user has not seen it; no pictures, no live test. (4) Aiming or loading may show as busy (review P3). Study: indemma-knowledge readings/skill-acts-2026-12-22. Decisions: ADR 0528.

## Where the rest runs, 2026-12-22

From the coordinator (Orga): on the laptop only read and edit; it does pictures only, in slow mode. The four smokes (skill_acts, architecture, combat, scripts_compile), imports and builds run on the test machine, after the 13:00 bake of 2026-12-22, from the worktree mume3d-skills. The C++ line tests too, from mume3d-libs-skills (build/, at most 2 jobs). Push edits from the laptop and pull them there first. Nothing lands until PLEASE LAND is on the board.

## Absorbed backstab and aiming, 2026-12-22

Built on both branches: "X fails to backstab you/Y." and "You fail to backstab Y." are read as backstab failed, detail absorbed; the thrust lands, the victim is held a moment and turns, no wound and no blood. THE WORDING COMES FROM THE USER'S MEMORY (2026-12-22: "says something like 'X fails to backstab you.' i think"); no log confirms it. No conflict: the known failure lines (sensed a danger, caught you by surprise, easily avoids your backstab, tried to sneak up and backstab you) share no wording with it, and an ordinary absorbed blow never has backstab as its verb (searched all of keep/mume-logs and keep/info/logs: one hit, player prose). Review P3 (aiming or loading shows as busy) was real by the code, unmeasured in the logs (no timed shot or load): MUME prints nothing at the start of a shoot or load, so after 2 s an unengaged player looked about. The player's own shoot or load command now keeps busy off until its prompt.

## Second review, 2026-12-22

HOLD at libraries c6a1c09c88 and client 769bd4ad00, by a fresh reviewer, by reading. Findings 1 to 6 fixed with tests: the stab took a look-alike or lost a victim MUME had already removed; another's unnamed rite put the player into it; another's create focus read as corrupt; a second shoot or load showed busy; a bash typed with a cast stayed on the figure; two backstabbers shared one hold. Left: (7) an ordinary blow in the second of the thrust may turn the victim early; reserving the two would pass the blow queue's lag cap and cut the stab short, so it stays. (8) NOT BUILT though named in the scope: others' sneaking faded, and the hidden player's own translucency; the user decides with the look.

## Independent review 2026-12-22 · 534f7033d7cb · indemma-reviewer-medium (fresh subagent)

- reviewer: indemma-reviewer-medium (fresh subagent)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 534f7033d7cb
- verdict: land
- check: skill_acts_smoke
- remaining: others' sneaking faded and the hidden player's own translucency are not built; the user's look is outstanding
- source: feat524-review-2.md in the side-session notes; libraries judged at b5dabeb1fb, checks TestCombatLines
- recorded_by: 02a725fe-e164-4782-b5b4-03d9faa32d39

## State, 2026-12-22 09:50

Review: LAND at client 534f7033d7 (carries the Changelog and Fixes trailers) and libraries b5dabeb1fb, by reading only. NOTHING COMPILED OR RUN at these tips. Next, on arch after the 13:00 bake: pull both worktrees (mume3d-skills, mume3d-libs-skills), C++ line tests at 2 jobs, then in one run the smokes skill_acts, architecture, combat, scripts_compile, then test_sound_catalogue and test_fact_owners in full. Once libraries 3b9f3ba41c is on their main: bring feat/skill-lines-100-1222 onto it, run its suites again, set the client's and MMapper's pointer as that batch did (ask who moves MMapper's first). Then PLEASE LAND, libraries first, saying the user's look and the fading are open. The laptop pushes indemma-libs over git@github.com, its https remote has no login. The list for the user's look: feat524-what-you-will-see.md in the side-session notes.

## Fading, 2026-12-22

The user, 2026-12-22, asked by the session Wrapping up whether to build the fading: "Do it now". Branch feat/skill-fade-524-1222 on top of 534f7033d7: the hidden player and another's sneaking walk are 30 % see-through. It lands SECOND and only after the user's look; the animations do not wait for it. Gap: another standing in hiding is told only by "(hidden)" in the room's text, not by a message the client reads, so it is drawn whole. Compatibility renderer: whole. Two pictures asked of the coordinator (tools/fx_capture.gd --only=stealth-hidden,stealth-sneaking). Replaces the earlier "not built".

## Fading review, 2026-12-22

HOLD at 258c9ead32: a mesh's transparency shows on Forward+ only, so Mobile drew nothing. Rebuilt on see-through materials, which all renderers draw. Left as known limits: a sneaking line that comes before Room.Chars Add or Remove may veil a look-alike for 2 s; a sneaking rider's mount is veiled, not the rider. The door fade uses the same property and so never shows on Mobile: older than this work, worth its own ticket. No pictures: the user said "skip more screenshots for now" and has not asked for these.

## Pictures, 2026-12-22

The user, 2026-12-22, asked by the session Wrapping up "Take two pictures of the stealth fading this afternoon?": "Yes, take them". Two only, after the fading's review and tests, each with a solid figure beside the faded one. The fading lands only after the user's yes to them.

## Fading, second look, 2026-12-22

Accepted as limits of the veil, with the user's look: no shadow under a veiled figure; a hit tint, condition tint, shell or hover rim shows at about 30 % on it, and a flame or water in front of it is dimmed; silhouette creatures and the capsule stay solid; the first hide may hitch once, its materials are not in the shader warm-up. The review's one blocking point, a check that could not pass, is fixed.

## State, 2026-12-22 11:30

Both client branches reviewed LAND, by reading only, NOTHING RUN: animations feat/skill-acts-524-1222 @ 534f7033d7 (recorded), fading feat/skill-fade-524-1222 @ 40e23593a3 on top of it (reviewer claude-opus-5-6, feat524-review-fading.md; record it with tools/ticket_review.py only AFTER the animations have landed, so that their record is not replaced). Libraries b5dabeb1fb. Next: Orga says when bake1300 has landed; then on arch the C++ line tests at 2 jobs, the four smokes in one run on the fading tip and skill_acts on the animations tip, test_sound_catalogue, test_fact_owners, and the two pictures (tools/fx_capture.gd, --only=stealth-hidden,stealth-sneaking), run by this session. Land order: libraries, animations, then the fading after the user's yes to the pictures.

## Paused, 2026-12-22 17:30

Paused on the user's word (relayed by the session Wrapping up) until that session wakes this one. Everything is pushed: libraries feat/skill-lines-100-1222 @ b5dabeb1fb, animations feat/skill-acts-524-1222 @ 534f7033d7, fading feat/skill-fade-524-1222 @ 40e23593a3, all reviewed LAND by reading. No build, test, gate or picture has run at these tips. Next, in order: C++ line tests, the four smokes, test_sound_catalogue and test_fact_owners on arch; the two stealth pictures; the libraries onto the FEAT.715 sync once it is on their main; hand over libraries, then animations; the fading only after the user's yes to the pictures.

## State, 2026-12-22 20:12

The pause is over. Libraries: feat/skill-lines-100-1222 @ 780a841e14 = b5dabeb1fb plus the sync 3b9f3ba4, merged without a conflict; suites not run yet. Agreed with C++ libraries and sync: their batch lands first, this one second, and they make the one MMapper pin commit once our suites are green. The client does not pin the libraries. Client tips are unchanged and merge clean with prep/afterbake-1222; animations 534f7033d7 go in round 2 with the libraries. No bake needed. Waiting for LANDED of bake1300 and the coordinator's word for the C++ build, four smokes and two pictures. The fading waits for the user's yes to the pictures.

## Library notes, 2026-12-22 20:50

Libraries 780a841e14: 16 of 16 and 37 of 37 suites green on arch, handed over; MMapper's pin f1516c542e by C++ libraries and sync, with the same casting() condition removed in MMapper's parser. Two small notes from that review, not blocking and not checked against MUME: OwnCastTracker does not look at the game state, so eight spinner turns at a menu would tell busy; entering the game does not reset the turn count. The client's gate runs with INDEMMA_LIBS_DIR on a checkout of 780a841e14.

## Fading: smokes and pictures, 2026-12-22 23:55

feat/skill-fade-524-1222 @ 294d063d39 (on main efd2add370): the four smokes pass. skill_acts_smoke had found a real fault (an untyped array in SkillActs._stealthy: one sneaking off or leaving a hiding place stayed see-through), fixed in f1db403c06, read by a fresh reviewer: LAND. The two pictures the user allowed are taken, Forward+ only, on the test machine: storage/topics/skill-fade-524/pictures/fx-stealth-hidden.png and fx-stealth-sneaking.png. Open: the user's yes to the look, then the landing gate and PLEASE LAND.

## Independent review 2026-12-22 · f1db403c0624 · indemma-reviewer (fresh subagents)

- reviewer: indemma-reviewer (fresh subagents)
- model: claude-opus-5-6 to 40e23593a3, claude-sonnet for f1db403c06
- day: 2026-12-22
- sha: f1db403c0624
- verdict: land
- check: skill_acts_smoke
- remaining: the user's look at the skill animations in play is outstanding
- source: feat524-review-fading.md in the side-session notes; the fix f1db403c06 read by a second reviewer
- recorded_by: 02a725fe-e164-4782-b5b4-03d9faa32d39

## The user's yes to the fading, 2026-12-23

Shown the two pictures (player hidden, another sneaking in, about 30 % see-through) and asked "Should the fading for hidden and sneaking figures land as the two pictures show it?", the user answered on 2026-12-23: "Yes, land it". This is about the look of the fading only, not the skill animations in play.

## Independent review 2026-12-22 · f1db403c0624 · indemma-reviewer (fresh subagents)

- reviewer: indemma-reviewer (fresh subagents)
- model: claude-opus-5-6 to 40e23593a3, claude-sonnet for f1db403c06
- day: 2026-12-22
- sha: f1db403c0624
- verdict: land
- check: skill_acts_smoke
- remaining: the user's look at the skill animations in play is outstanding
- source: feat524-review-fading.md in the side-session notes; the fix f1db403c06 read by a second reviewer; recorded again because the hand-over of the fading dropped the first record
- recorded_by: 02a725fe-e164-4782-b5b4-03d9faa32d39

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
