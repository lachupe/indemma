---
id: "FIX.1909"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each way shows what it leads to: land and sky for a way out into the open, never sky towards an underground room, a stair or dark towards a room storeys above or below"}
topic_plan: "self"
fast_check: "way_beyond_smoke once it judges right"
deep_check: "pictures of one way per group"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop", "Caves session (Sonnet)", "f84ba557-bd72-40c9-9e92-6ef8eaad1623"]
landed: "bb9cb9e40d72 2026-12-29"
landed_work: "9add4e0437d2"
review: {"reviewer": "fresh independent reviewer", "model": "Claude Opus 5.6", "day": "2026-12-28", "sha": "62551fe5a089", "verdict": "land", "check": ["test_cave_shell.py", "test_cave_shell_ways.py", "test_cave_shell_census.py"], "remaining": "123225 up is a hidden way and stays closed (FIX.1938); 60850: the game holds the sky back while the drop shows; pictures after the bake", "source": "storage/bugfix-1226/1909-cave-ends-review.md (laptop)", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "landed": "bb9cb9e40d72 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1909 — Underground ways show open sky or a black void where no room is drawn across
## Goal and scope

Request: split from FIX.1756 by the lead session, 26 Dec 2026, after pictures showed sky and black voids through underground ways.
Outcome: every underground way with no drawn room across shows what it leads to.
Depends on: FIX.1756 (part branch fix/1756-doorway-part-1226 @ dcb0c00f18); FIX.1796 (blind shell ends, fix/bugfixing-laptop-1226b @ fc127ae8e5) owns the blind ones.
Constraints: a hidden way not discovered shows nothing (FIX.1796 rule); deathtraps are not drawn as rooms but their exit reads deadly; no new mark.

First step: sort the ways by where they LEAD, then judge each group on pictures, not on rays alone:
1. a way out into the open should show land and sky (where only a bare plain shows, the fault is the missing land at that height);
2. a way to an underground room must never show sky;
3. a way to a room storeys below or above needs its stair or the dark.
Three groups, three wanted pictures. The judge is "what the way leads to".

## Acceptance

- Each of the three groups has a picture showing the wanted thing, and a count over the map with every exception named.
- 113256 east, 17294 west, 37442 north and 797 north show what they lead to.
- The remaining sides of FIX.1756 are settled: 11719 east and the other deathtrap ways (105440 E, 13340 W, 13342 S, 13347 N, 13345 E, 13382 N, 5820 W) and the open shell mouths (83 of the 166 shell ends).

## Validation

way_beyond_smoke, red and not yet a judge, on branch fix/1756-way-beyond-test-1226 @ 21d6a2bcc0. It stays off any landing branch until it judges right.

## Decisions and evidence

Seen (hour 13, <storage>/bugfix-1226/1756-pics/truth/sheet.png):
- 113256 east: open sky and plain through the opening. 17294 west: sky through a crack; its label reads "A Narrow Gully".
- 37442 north and 797 north: black void behind the opening (the test passes 797 north, wrongly).
- 11719 east and 5820 west: dark, with skull sign and DEATH label, likely no fault. 9215 north: closed rock, the test likely wrong.

Unproven counts (the test is wrong both ways): 705 underground ways have no drawn room across; it fails 330 of them: shell 186, open 82, bake 62 (19 only for a deathtrap without a Blind mesh). List: <storage>/bugfix-1226/1756-beyond-330.txt. Background: <storage>/bugfix-1226/1756-findings.md.
Sky through shell or baked ways may need a bake (not traced).

## Handoff / resume

Updated: 2026-12-26
Commit: none for this ticket
Implemented: none
Validation: none
Next action: sort the ways by destination.
Blockers / unverified: the counts above.

## Note 2026-12-26

way_beyond_smoke also misses every kit layer (SideKitDraw sets MultiMesh.buffer without SideDraw.META_ROW or BatchPoses), so kit doors and walls were not in its geometry: its bake counts in particular are wrong. Read multimesh.buffer for those.

## Note 2026-12-26

Look here too: the exits of 123176 and 123174 end flush at lit rock (the built room 123186 stands level beside them, FIX.1892), so an exit is drawn as a wall.

## The user's decision, 2026-12-26

Cave exits that lead outdoors show the real outdoors, at the current time of day and in the current weather. The user: "Cave exits that leave outdoor should show outdoor. Current, day time and current weather". Holds for all 168 underground ways that lead outdoors, also those that carry the dark of the FIX.1756 part or are closed; replaces the lead session's interim "leave the dark". Ways to underground rooms stay dark; deathtraps, undiscovered hidden ways and closed doors stay as they are. Next: analysis per way and a proposal to the lead session, extending the present cave mouth light (MapLighting.open_mouths, sees_outside) and look-out (looks_out, instance_surround) by one rule read from the far room.

## Independent review 2026-12-26 · 6f09bbd756e1 · Opus reviewer a9131a75e868ff79a (independent, read only)

- reviewer: Opus reviewer a9131a75e868ff79a (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 6f09bbd756e1
- verdict: land
- check: face_opening_smoke
- remaining: a part only: 113256 north still shows sky through a gap between two wall pieces; the ways into the open (17294 west and the rest) show no real land; 797 north; a picture per group; the rest of FIX.1756; 123174/123176 and the blind ends after the bake
- source: storage/bugfix-1226/1909-1913-review.md
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## Part delivered 2026-12-26

Part, no Fixes line: claude/fix-1909-1913-cave-exits-0e0db1 @ 6f09bbd756 (cure alone: fix/1909-frames-1226 @ a5e535afad). MapRoomView.abuts() compared rectangles of rooms in different coordinate frames; it now answers false across frames. 7 underground sides gain their dark, among them 113256 east and north. Test: tests/face_opening_smoke.gd, other_frames. Corrected counts (probe/1909-outdoor-1226): the mouth rule already lights 235 underground rooms, so 'only 13 draw daylight' was wrong. 168 ways lead from 163 underground rooms into the open; 124 of them are baked cave mouths. The earlier split by storey gap compared heights of different frames and says nothing. Not met: 113256 north still shows sky through a gap between two wall pieces right of the door (cause not found; FIX.1941 and FIX.1922 look alike, not proven). The line 'a way out into the open shows land and sky' is not met: the sampled mouths show sky and a bare plain, the built doorways black. The user's decision of 2026-12-26, relayed by the lead session, is that they show the real outdoors with the current time and weather: next step on its own branch. Also left: 17294 west, 797 north, a picture per group, 123174/123176 and the blind ends after the bake.

## Outdoors view: go, 2026-12-26

The lead accepted the proposal on the user's words ("Cave exits that leave outdoor should show outdoor. Current, day time and current weather"): one derived rule from the far room's sky, view anchored at the far room, rain and snow outside the opening included, ways with a door counted first, slit at 113256 north explained before the sky gets brighter. Branch fix/1909-outdoor-view-1226 from 6f09bbd756.

## The user's choice for the outdoors view, 2026-12-27

After the trial pictures at 545 north (portal by day and in rain) and its price, the user chose: "Simple view. Keep today's sky and flat plain at the exits, only with the right light and weather." No portal, no near rooms. The portal trial works and is written up (laptop storage/bugfix-1226/1909-portal3, 1909-portal-545.png) should it be wanted later.

## Left after the outdoor view on main (2026-12-27)

The outdoor view (fix/1909-outdoor-view-main-1227) does not close this ticket. Left: the part that takes the dark box away behind a way out. It changes MapRoomView.dark_behind, which only fix/bugfixing-laptop-1227a has, so it stays on fix/1909-outdoor-view-1226 and comes as a small follow-up after 1227a has landed. Until then, on a main that holds 1227a without the follow-up, a level way out that 1227a gives a dark box keeps it: 774 north is one seen (the old-code run listed it). Ways the box stands behind today on main: none, main has no dark box.

## Rooms that keep today's sky (2026-12-27)

On fix/1909-outdoor-view-main-1227, 695 rooms under rock show the sky, plain and weather at their ways out. 14 rooms with a way out keep today's sky and so are still wrong, because the sky is one per room and would also show behind something that is not drawn: by an open way into a room not drawn beside them 3156 17395 9204 34357 111353 113256 118907 123219 123225; only by ways with doors 2976 18381 34061 111942 (the door state is not read for holding back: group too small to add it); over a drop the view shows 60850. None of 545 774 797 986 17294 105039 646 is among them. A cure that covers these needs the sky set per opening (something dark behind the other way, which is what MapRoomView.dark_behind on fix/bugfixing-laptop-1227a does), not per room: after 1227a lands, check these 14 with its dark box and drop the hold-back. Also left: the dark box still stands behind a way out once 1227a is in (774 north seen), see the note above; B-group rooms are FIX.1997.

## Independent review 2026-12-27 · 9e44ce78e951 · fresh Opus subagent (indemma-reviewer)

- reviewer: fresh Opus subagent (indemma-reviewer)
- model: opus
- day: 2026-12-27
- sha: 9e44ce78e951
- verdict: land
- check: outdoor_ways_rule_smoke, outdoor_ways_smoke
- remaining: The dark box behind a way out once 1227a is in (774 north seen); 14 rooms keep today's sky (3156 17395 9204 34357 111353 113256 118907 123219 123225 2976 18381 34061 111942 60850); group B rooms are FIX.1997.
- source: <storage>/bugfix-1226/1909-review.md
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## Water and the sky below the horizon (2026-12-27, replaces the counts above)

On 230bb07302: a way into an UNDERWATER room is not a way outdoors (797 north showed blue sky at the bottom of a lake). Such ways, left as they were: 797 north, 3156 south, 3167 west, 14675 west, 18157 south (5). At a level way out the sky below the horizon now follows the outside light (it was the dark backdrop: a band between sky and plain). Count on the real map: 722 ways in 691 rooms show the outside; 13 rooms keep today's sky: by an open way 9204 17395 34357 111353 113256 118907 123219 123225; only by ways with doors 2976 18381 34061 111942; over a drop 60850.

## Independent review 2026-12-27 · 230bb07302c2 · fresh Opus subagent (indemma-reviewer)

- reviewer: fresh Opus subagent (indemma-reviewer)
- model: opus
- day: 2026-12-27
- sha: 230bb07302c2
- verdict: land
- check: outdoor_ways_rule_smoke, outdoor_ways_smoke
- remaining: The dark box behind a way out once 1227a is in (774 north seen); 13 rooms keep today's sky (9204 17395 34357 111353 113256 118907 123219 123225 2976 18381 34061 111942 60850); group B rooms are FIX.1997. Judged at cc4edc7ac9; 230bb07302 changes only the facts row text.
- source: <storage>/bugfix-1226/1909-review.md
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## After the merge with nb2 (2026-12-27, replaces 'dark box left over')

On fix/1909-outdoor-view-main-1227 @ cc0658d2c4 (merged with origin/main afe17b05de): the dark behind a doorway is now left away where the view shows the outside, by the same rule as the sky (OutdoorWays.shows_outside and ChimneyLevels.drop_shown); it stays at ways into roofed rooms, under water, rooms over a drop and the rooms that keep their own sky. The dark-box part is no longer left over. What remains: the 13 rooms (9204 17395 34357 111353 113256 118907 123219 123225 2976 18381 34061 111942 60850), and FIX.1997, FIX.2003.

## Independent review 2026-12-27 · cc0658d2c46d · fresh Opus subagent (indemma-reviewer)

- reviewer: fresh Opus subagent (indemma-reviewer)
- model: opus
- day: 2026-12-27
- sha: cc0658d2c46d
- verdict: land
- check: outdoor_ways_rule_smoke, outdoor_ways_smoke
- remaining: 13 rooms keep today's sky (9204 17395 34357 111353 113256 118907 123219 123225 2976 18381 34061 111942 60850); FIX.1997 (mixed-sky and black-sky rooms); FIX.2003 (wedge at 774).
- source: <storage>/bugfix-1226/1909-review.md
- recorded_by: f84ba557-bd72-40c9-9e92-6ef8eaad1623

## Frame time (2026-12-27)

tools/frame_cost_probe.gd, warm-up off, rented machine, row base, FIX.1909 @ 230bb07302 against main 7f21d64c93: room 545 (a way out) frame 20.50 against 20.14 ms, GPU 0.79 against 0.78, CPU 0.69 against 0.70, 295 draws both; room 6820 (no change expected) frame 18.62 against 21.28 ms, GPU 0.87 against 0.87, 297 draws both. No measurable cost. The later commits only leave dark rock out.

## Independent review 2026-12-28 · e307059c8771 · indemma-reviewer-medium (fresh agent)

- reviewer: indemma-reviewer-medium (fresh agent)
- model: opus
- day: 2026-12-28
- sha: e307059c8771
- verdict: land
- check: outdoor_ways_rule_smoke, face_opening_smoke
- remaining: A part, the ticket stays open: 100838 east, 112397 east and the ways up of 111353, 123219, 111942, 123225, 60850 are closed by the baked shell; 17395 east dark band (looks like FIX.2003); 37442 north; deathtrap ways of FIX.1756 and a picture per group
- source: <storage>/bugfix-1226/1909-rest-review.md
- recorded_by: 10f7a42d-e84c-480f-badb-09d29d66b32d

## Left after e307059c87 (part)

Bake: the cave shell's rock closes 100838 east, 112397 east and the ways up of 111353, 123219, 111942, 123225, 60850 (bake/cave_shell/rooms.py end_of). Client: 37442 north not fully closed; 17395 east dark band, looks like FIX.2003; deathtrap ways and a picture per group not done. Latent, no room known: shell_ends_open() calls every same-frame shell way closed, a deathtrap right across would show sky. Old wall gaps at 9204 east and 4599 now show blue instead of black. Evidence: storage/bugfix-1226/1909-rest-*.

## Independent review 2026-12-28 · 3f25bb513667 · fresh Opus subagent (join review)

- reviewer: fresh Opus subagent (join review)
- model: opus
- day: 2026-12-28
- sha: 3f25bb513667
- verdict: land
- check: outdoor_ways_rule_smoke, face_opening_smoke
- remaining: Part: 100838 e, 112397 e and the ways up of 111353 123219 111942 123225 60850 (baked rock), 17395 e, 37442 n, deathtrap ways, a picture per group
- source: storage/bugfix-1226/1909-join-review.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Landed (2026-12-28)

fix/1909-rest-1228 @ 3f25bb5136 is on main since 6a2070b584 (package nb4d). Superseded branches and probes are kept in bugfix-1226/1909-all-branches.bundle. Left: see the review's remaining list.

## Pictures on main 6a2070b584 (2026-12-28)

bugfix-1226/exit-pics, 13:00 clear: 34357 w, 13671 w, 2976 s, 18381 s, 66718 n, 37370 n, 112397 s show the day's sky; 13671 w at 23:00 in rain shows night and rain. 34357 east (the reviewer's doubt) shows no sky: the stair's vault closes it. 66718 n climbs, so sky without the plain, by the rule. 18381 s: a hairline of sky between the way's frame and the shell on the right.

## The user: fix all seven (2026-12-28)

Asked how to go on with the exits the shell's rock closes (100838 e, 112397 e, up of 111353 123219 111942 123225 60850), the user chose 'Fix all seven': open the rock in the bake; it waits for a later bake.

## Cave exits still closed: cause and cure (2026-12-28)

Branch fix/1909-cave-ends-1228. Two causes. 1) frame_ways_out() missed one-way exits and exits to land its own frame holds elsewhere: 27 ways out more, none lost (112397 east, 100838 east, 17874 west, 98609 west, 119788 south and others). 2) every way up's lining ended in a dark lid: about 150 lead under the open sky and now end open (111353, 123219, 111942, 60850 and others). 123225 up is a hidden way and stays closed rock (FIX.1938). 60850: the rock is open, but the game holds the sky back there while the place shows the drop below it. Waits for a bake after the second one of 12-28.

## Independent review 2026-12-28 · 62551fe5a089 · fresh independent reviewer

- reviewer: fresh independent reviewer
- model: Claude Opus 5.6
- day: 2026-12-28
- sha: 62551fe5a089
- verdict: land
- check: test_cave_shell.py, test_cave_shell_ways.py, test_cave_shell_census.py
- remaining: 123225 up is a hidden way and stays closed (FIX.1938); 60850: the game holds the sky back while the drop shows; pictures after the bake
- source: storage/bugfix-1226/1909-cave-ends-review.md (laptop)
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Seen from above, 2026-12-28

The user, on a picture of 100528 from above (<storage>/rented/results/mapedit-1132-1227-1228-074907-3181020/pics/passage.png): "Whats up with all the blue around it?"
Cause: the sky is one background for the whole room (MapLighting.target(), way_out), so with a way out into the open the cave stands as a rock island in
the day's sky, with pieces of the flat plain beside and under it. Meant for the look out through the opening; from the raised camera it lies all round the cave.
Proposed, waiting for the user: sky and plain show only through the opening; round the rock, seen from above, the dark of any other cave.

Asked "should the blue around caves go away when seen from above?" (recommended: yes), the user answered, 2026-12-28: "yes, improve terrain. Also squares are not so nice".
Read as: no sky-blue round the rock seen from above; and the land outside a way must not lie there as flat, hard-edged square tiles (the green
squares left and below in the picture above) but read as terrain, or not be seen from above at all. Look out through the opening: unchanged.

## Note 2026-12-28

Handed over for landing with FIX.1938 (fix/1938-hidden-cave-ways-1228 @ 93302c085e, later bake). 'Seen from above' is now FIX.2176. After the bake, pictures at 13h, clear: up of 111353, 123219, 111942, 108047, 7314; 112397 east, 100838 east, 17874 west; then close. Bugfixing laptop ends 2026-12-28; notes: storage/bugfix-1226 on arch (HANDOVER-2026-12-28.md).

## Decisions and evidence

28 Dec, closing pictures on storage/topics/bugfixing-1224b/seen-nb5-closing.png (main 1b3a1ecfb6), judged by the bug fixing session for the owner: 113256 east dark towards Trolls, 17294 west land and sky into the gully, 37442 north dark with the room four storeys down, 797 north dark towards the lake bottom. All four show what they lead to. Not pictured here: 11719 east, the deathtrap ways and the open shell mouths.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
