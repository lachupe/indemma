---
id: "FIX.1440"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Game UX/UI"
verification: {"scenario": "After a private tell and then a group tell the reply key answers the private teller, and only the group sound plays"}
topic_plan: "self"
fast_check: "tests/last_teller_smoke.gd"
deep_check: "tests/fight_sounds_smoke.gd"
stage: "handed-over"
branch: "fix/log-group-1222@7c984eceeaa71cf2b331872861912635c1ae1305"
worktree: "mume3d-loggroup1222"
stage_note: "Merged with main 4d94045b67, one owner LastTeller.first_copy(); merge reviewed LAND by a fresh reviewer (<storage>/topics/ux-review-1221/review-1440c.md); 15 smokes green on this commit, architecture_smoke among them; facts.py, layers.py, test_frame_scopes, test_fact_owners green. No landing gate (night order). No bake."
assignment: {"session": "96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "name": "Game UX/UI", "machine": "archalpha", "worktree": "mume3d-loggroup1222", "branch": "fix/log-group-1222@7c984eceeaa71cf2b331872861912635c1ae1305", "started": "2026-12-22T06:39:31Z"}
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI"]
review: {"reviewer": "fresh reviewer agent (indemma-reviewer)", "model": "opus", "day": "2026-12-22", "sha": "7c984eceeaa7", "verdict": "land", "check": ["last_teller_smoke"], "source": "side-session notes, review-six-tips-1222.md, 2026-12-22", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
---

# FIX.1440 — A group tell counts as a private tell: the reply key then answers that player alone, and the private tell's sound plays
## Goal and scope

LastTeller.from_speech() (src/runtime/session/last_teller.gd:40) takes any <tell> markup that begins with a name for a tell to the
player, "Kili tells the group '...'" too. session_controller.gd:712 then makes Kili the one the reply key answers, and the sound of a
private tell plays beside the group tell's.
Outcome: a group tell never changes whom the reply key answers and has only its own sound.

## Acceptance

- After a private tell from Ellara and then a group tell from Kili, the reply key still answers Ellara.
- A group tell plays the group sound once and the private tell's sound not at all, whichever way it arrives (markup, channel, Log line).

## Validation

tests/last_teller_smoke.gd, tests/fight_sounds_smoke.gd

## Decisions and evidence

Found while proving FIX.1268 (<storage>/topics/ux-review-1221/verify-1264-1266-1268.md); read again in the code by the UX session, 2026-12-22.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build on fix/log-group-1222
Blockers / unverified: none

## Built 2026-12-22

fix/log-group-1222 @ 34041dcde5: LastTeller.is_group_tell() is the one rule, for the reply key, the sounds, Communications and the group calls. Never compiled or run. Next: fresh review, then tests.

## Review 2026-12-22

Fix first (<storage>/topics/ux-review-1221/review-1440.md): MMapper.Comm.Group carries colour codes in the speaker (mumexmlparser.cpp:577), so live copies never pair. The client cleans it once on arrival; the library session is asked to repair the source. FIX.1266 on the same branch: land after tests.

## Repaired 2026-12-22

fix/log-group-1222 @ 88440b5391: ProtocolDecoder takes colour codes out of Comm.Group and Comm.Channel.Text as they arrive; a group tell floats over the world once. Read by the UX session. The library session repairs the source in its fix/review-batch-1222. Tests queued, logs in <storage>/topics/ux-review-1221/tests-1440/.

## Note 2026-12-22

Merge with main @ 329682fa9c reviewed LAND (<storage>/topics/ux-review-1221/review-1440c.md); after it only documents changed. Suspected, never recorded, not done: a channel text whose destination is the group and whose text is the bare words, said by another player, would count as a private tell (LastTeller.from_channel does not read the destination; the same on main); a wall clock stepping back could hide a repeated line in Communications.

## Independent review 2026-12-22 · 7c984eceeaa7 · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 7c984eceeaa7
- verdict: land
- check: last_teller_smoke
- source: side-session notes, review-six-tips-1222.md, 2026-12-22
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
