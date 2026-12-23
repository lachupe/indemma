"""Where an unlanded branch is (tools/status_landings.py): the coordinator's plan, the requests that name a commit, and
the branches nobody handed over."""
import datetime
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_board  # noqa: E402
import status_landings  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402

from tests.status_support import patch_status_env  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")
OLD, MID, TIP, OTHER, BASE = (letter * 40 for letter in "abcde")
GRAPH = {TIP: [MID], MID: [OLD], OLD: [BASE], OTHER: [BASE]}


def ago(hours: float) -> str:
    return status_store.stamp(NOW - datetime.timedelta(hours=hours))


def branch(name: str, sha: str, hours: float = 5) -> dict:
    return {"name": name, "sha": sha, "committed": int((NOW - datetime.timedelta(hours=hours)).timestamp())}


def event(kind: str, hours: float, **fields) -> dict:
    return {"at": ago(hours), "machine": "one", "kind": kind, **fields}


def asked(hours: float, text: str, **fields) -> dict:
    return event("message", hours, **{"id": f"m{hours}", "request": True, "to": "coordinator", "session": "s1", "name": "Caves",
                                      "text": text, **fields})


def planned(hours: float, package: str, *entries: tuple[str, str], **fields) -> dict:
    return event("plan", hours, package=package, entries=[{"branch": name, "sha": sha} for name, sha in entries], **fields)


def board(*events: dict, branches=(("fix/a", TIP), ("fix/b", OTHER)), **more) -> dict:
    return {"main": "abc", "notes": [], "records": [], "goals": "", "machines": [], "unlanded": GRAPH, "landed": [],
            "branches": [branch(*one) for one in branches], "events": sorted(events, key=lambda one: one["at"]), **more}


def places(*events: dict, **more) -> dict:
    return status_board.where(board(*events, **more), NOW)["places"]


class Requests(unittest.TestCase):
    def state(self, *events: dict, name: str = "fix/a", **more) -> tuple[str, str]:
        one = places(*events, **more)[name]
        return one["state"], one["sha"]

    def test_a_positive_please_land_with_branch_and_commit_is_a_hand_over(self):
        for text in (f"PLEASE LAND fix/a @ {TIP}. FIX.1, reviewed, no bake.", f"Done.\nLAND PLEASE: `fix/a` @ `{TIP[:10]}` (reviewed)",
                     f"Please land the branch origin/fix/a ({TIP[:7]})", f"PLEASE LAND fix/b @ {OTHER} (text only) and fix/a @ {TIP}",
                     f"PLEASE LAND, two hand-overs from us (both reviewed).\nA) fix/b @ {OTHER}. No bake (prints withdrawn for the freeze; 5 may "
                     f"differ).\nB) fix/a @ {TIP}. NEEDS BAKE.",
                     f"PLEASE LAND two branches, in this order, because the new core sends speech twice. 1. lachupe/indemma fix/a @ {TIP} (FIX.1)"):
            self.assertEqual(self.state(asked(3, text)), ("handed over", TIP), text)

    def test_any_other_request_with_branch_and_commit_is_to_be_read_and_does_not_wait(self):
        for text in (f"Performance: (1) Please leave fix/a @ {TIP} OUT of the next package for now. Its review says LAND WITH NOTES",
                     f"Hand-overs: (2) FIX.1414, fix/a @ {TIP}: for your ONE combined gate, NOT yet for landing. I send PLEASE LAND after the pictures.",
                     f"House kit: fix/a is now {TIP[:10]} (last fixes merged). NOT the final SHA yet, that follows by 11:30.",
                     f"I need arch: import, inspector_smoke. Branch fix/a @ {TIP}, worktree x. Please tell me when I may.",
                     f"Not a PLEASE LAND fix/a @ {TIP}",
                     f"I will send PLEASE LAND fix/a @ {TIP} at noon"):
            data = board(asked(3, text))
            read = status_board.where(data, NOW)
            self.assertEqual([(one["branch"], one["sha"]) for one in read["named"]], [("fix/a", TIP)], text)
            self.assertEqual((read["places"]["fix/a"]["state"], status_board.queue(data, NOW)["waiting"]), ("named in a request", []), text)
            shown = status_landings.excerpt(text, "fix/a", TIP)
            self.assertIn("fix/a", shown)
            self.assertIn(shown, status_board.render(data, NOW))
            self.assertIn("Named in a request, read it · 1", status_page.landing_queue(data, NOW))

    def test_innocent_words_and_line_breaks_keep_a_hand_over_waiting_without_a_mark(self):
        for text in (f"PLEASE LAND fix/a @ {TIP}. The gate timed OUT twice, then passed.", f"Before the next bake PLEASE LAND fix/a @ {TIP}",
                     f"PLEASE LAND fix/a\n{TIP}", f"PLEASE LAND\nfix/a (FIX.1, reviewed)\nSHA: {TIP}"):
            one = places(asked(3, text))["fix/a"]
            self.assertEqual((one["state"], one["sha"][:40], one["marks"]), ("handed over", TIP, []), text)

    def test_a_condition_beside_the_hand_over_is_marked_and_still_waits(self):
        for words in ("only after the pictures", "once they pass", "when green", "but wait", "until noon", "on hold", "not yet", "only if green"):
            data = board(asked(3, f"PLEASE LAND fix/a @ {TIP}, {words}"))
            self.assertEqual(len(status_board.queue(data, NOW)["waiting"]), 1, words)
            for shown in (status_board.render(data, NOW), status_page.landing_queue(data, NOW)):
                self.assertIn("has a condition, read m3", shown, words)
        for text, marked in ((f"PLEASE LAND fix/a @ {TIP}. FIX.1. Not yet: the pictures are missing.", True),
                             (f"PLEASE LAND fix/a @ {TIP}. FIX.1. Gate passed. No bake. It counts memory after every task.", False)):
            self.assertEqual("has a condition" in status_board.render(board(asked(3, text)), NOW), marked, text)

    def test_a_later_message_that_names_a_waiting_or_planned_branch_is_marked(self):
        request, package = asked(5, f"PLEASE LAND fix/a @ {MID}"), planned(4, "p", ("fix/a", MID))
        mark = "later message names it, read m2"
        for taken in ((request,), (request, package), (package,)):
            for text in ("Please leave fix/a out", f"fix/a is now {TIP[:10]}", f"PLEASE LAND fix/a @ {OLD}"):
                for shown in (status_board.render(board(*taken, asked(2, text, request=False)), NOW),
                              status_page.landing_queue(board(*taken, asked(2, text)), NOW)):
                    self.assertIn(mark, shown, text)
            self.assertNotIn("later message", status_board.render(board(*taken, asked(2, f"PLEASE LAND fix/a @ {TIP}")), NOW))
            self.assertNotIn("later message", status_board.render(board(asked(6, "about fix/a"), *taken), NOW))
        for sender, marked in (("s1", True), ("s9", False)):
            said = asked(2, "fix/a has a fault", to="Shaders", session=sender)
            self.assertEqual(mark in status_board.render(board(request, said), NOW), marked)

    def test_a_second_branch_beside_a_hand_over_is_to_be_read_without_the_flag(self):
        read = status_board.where(board(asked(3, f"PLEASE LAND fix/a @ {TIP}. Also fix/b @ {OTHER} is ready.", request=False)), NOW)
        self.assertEqual([one["branch"] for one in read["named"]], ["fix/b"])

    def test_a_later_word_on_a_handed_over_branch_is_shown_beside_it(self):
        read = status_board.where(board(asked(5, f"PLEASE LAND fix/a @ {MID}"),
                                        asked(3, f"PLEASE LAND fix/b @ {OTHER}. Also: fix/a carries one commit too many ({TIP[:10]}). "
                                                 f"The hand-over stands at {MID[:10]}")), NOW)
        self.assertEqual((read["places"]["fix/a"]["state"], read["places"]["fix/a"]["sha"]), ("handed over", MID))
        self.assertEqual([(one["branch"], one["sha"]) for one in read["named"]], [("fix/a", TIP)])

    def test_no_commit_no_other_branch_and_no_other_receiver_is_a_hand_over(self):
        for request in (asked(3, "PLEASE LAND fix/a, it is ready"), asked(3, f"PLEASE LAND fix/a-b @ {TIP}"),
                        asked(3, f"PLEASE LAND fix/a @ {TIP}", to="Shaders"), asked(3, f"fix/a @ {TIP} is ready", request=False),
                        asked(3, f"PLEASE LAND indemma-libs fix/a @ {OTHER}")):
            self.assertEqual(self.state(request)[0], "not handed over", request["text"])

    def test_please_land_is_a_request_without_the_flag(self):
        self.assertEqual(self.state(asked(3, f"PLEASE LAND fix/a @ {TIP}", request=False)), ("handed over", TIP))

    def test_the_session_that_coordinates_receives_requests(self):
        hello = event("hello", 9, session="lead", role="coordinator")
        self.assertEqual(self.state(hello, asked(3, f"PLEASE LAND fix/a @ {TIP}", to="lead"))[0], "handed over")

    def test_a_newer_commit_replaces_the_older_one_and_never_the_reverse(self):
        first, second = asked(5, f"PLEASE LAND fix/a @ {MID}"), asked(3, f"PLEASE LAND fix/a @ {TIP} instead")
        self.assertEqual(self.state(first, second), ("handed over", TIP))
        self.assertEqual(self.state(first, asked(3, f"PLEASE LAND fix/a @ {OLD}")), ("handed over", MID))
        closed = event("message_state", 2, of="m3", state="done")
        self.assertEqual(self.state(first, second, closed)[0], "not handed over")

    def test_a_tip_that_moved_is_said_with_the_commits_after_it(self):
        one = places(asked(3, f"PLEASE LAND fix/a @ {OLD}"))["fix/a"]
        self.assertEqual(status_landings.moved(one), f"tip moved since: {TIP[:10]} (+2)")

    def test_a_rewritten_commit_asks_for_the_new_one_and_a_landed_one_is_gone(self):
        gone = "f" * 40
        data = board(asked(3, f"PLEASE LAND fix/a @ {gone}"))
        self.assertIn("handed-over commit rewritten, send the new SHA", status_board.render(data, NOW))
        self.assertEqual(status_landings.commits_to_check(data), [gone])
        self.assertEqual(self.state(asked(3, f"PLEASE LAND fix/a @ {gone}"), landed=[gone])[0], "not handed over")
        self.assertEqual(self.state(asked(4, f"PLEASE LAND fix/a @ {gone}"), asked(2, f"PLEASE LAND fix/a @ {TIP}")), ("handed over", TIP))

    def test_the_branch_above_another_is_not_handed_over_with_it(self):
        stacked = (("fix/a", MID), ("fix/top", TIP))
        found = places(asked(3, f"PLEASE LAND fix/a @ {MID}, fix/top builds on it"), branches=stacked)
        self.assertEqual((found["fix/a"]["state"], found["fix/top"]["state"]), ("handed over", "not handed over"))

    def test_withdraw_takes_back_that_commit_and_what_it_holds(self):
        request = asked(5, f"PLEASE LAND fix/a @ {MID}")
        for text in (f"WITHDRAW PLEASE LAND fix/a @ {MID} (sent 12-21): it overlaps", f"WITHDRAWN: fix/a @ {MID[:10]}",
                     f"I withdraw my hand-over of `fix/a` @ `{MID}`", f"fix/a @ {MID} is withdrawn", f"WITHDRAW fix/a @ {TIP}"):
            found = places(request, asked(3, text, request=False, name="Bake"))["fix/a"]
            self.assertEqual((found["state"], found["ended"]), ("not handed over", "withdrawn by Bake"), text)
        for text in (f"WITHDRAW fix/a @ {MID}. PLEASE LAND fix/a @ {TIP}", f"PLEASE LAND fix/a @ {TIP}. WITHDRAW fix/a @ {MID}"):
            self.assertEqual(self.state(request, asked(3, text)), ("handed over", TIP), text)
        self.assertEqual(self.state(asked(5, f"PLEASE LAND fix/a @ {TIP}"), asked(3, f"WITHDRAW fix/a @ {MID}")), ("handed over", TIP))
        self.assertEqual(self.state(request, asked(3, f"WITHDRAW fix/a @ {MID}"), asked(1, f"PLEASE LAND fix/a @ {MID}"))[0], "handed over")

    def test_a_newer_commit_handed_over_while_a_package_runs_waits(self):
        first, second = asked(5, f"PLEASE LAND fix/a @ {MID}"), asked(1, f"PLEASE LAND fix/a @ {TIP}")
        started = event("package", 3, package="p", branches=["fix/a"], step="STARTED p")
        gate = event("package", 0.5, package="p", branches=["fix/a"], step="land.sh --gate --bake")
        for local in ([], [branch("land/p", MID)]):
            self.assertEqual(self.state(first, started, gate, local_branches=local), ("in a package", MID))
            self.assertEqual(self.state(first, started, second, gate, local_branches=local), ("handed over", TIP))
        self.assertEqual(self.state(first, started, second, event("package", 0.1, package="p", branches=["fix/a"], step="LANDED abc"),
                                    local_branches=[branch("land/p", MID)]), ("handed over", TIP))
        self.assertEqual(self.state(first, started, event("package", 0.1, package="p", branches=["fix/a"], step="LANDED abc"),
                                    local_branches=[branch("land/p", MID)])[0], "not handed over")

    def test_a_failed_package_gives_its_branches_back(self):
        request, started = asked(5, f"PLEASE LAND fix/a @ {TIP}"), event("package", 2, package="p", branches=["fix/a"], step="STARTED p")
        self.assertEqual(self.state(request, started)[0], "in a package")
        self.assertEqual(self.state(request, started, event("package", 1, package="p", branches=["fix/a"], step="FAILED: gate"))[0], "handed over")

    def test_a_branch_inside_a_running_prep_branch_is_in_that_package(self):
        started = event("package", 1, package="p", branches=["prep/x"], step="STARTED p")
        found = places(asked(5, f"PLEASE LAND fix/a @ {MID}"), started, branches=(("fix/a", MID), ("prep/x", TIP)))
        self.assertEqual((found["fix/a"]["state"], found["fix/a"]["package"]), ("in a package", "p"))


class Plan(unittest.TestCase):
    def test_a_landed_branch_leaves_the_plan_and_an_empty_package_goes(self):
        said = planned(3, "p", ("fix/a", TIP), ("fix/b", OTHER))
        rows = lambda landed: [[one["branch"] for one in package["rows"]]
                               for package in status_board.where(board(said, landed=landed), NOW)["plan"]]
        self.assertEqual((rows([]), rows([TIP]), rows([TIP, OTHER])), ([["fix/a", "fix/b"]], [["fix/b"]], []))

    def test_packages_keep_their_order_the_last_word_wins_and_a_drop_ends_it(self):
        first, second = planned(5, "one", ("fix/a", TIP), order=2), planned(4, "two", ("fix/b", OTHER), order=1)
        self.assertEqual([package["package"] for package in status_landings.plan([first, second])], ["two", "one"])
        changed = planned(3, "two", ("fix/a", MID), order=3)
        self.assertEqual([package["entries"][0]["sha"] for package in status_landings.plan([first, second, changed])], [TIP, MID])
        self.assertEqual([p["package"] for p in status_landings.plan([first, second, event("plan", 1, package="one", drop=True)])], ["two"])

    def test_a_planned_branch_waits_in_one_place_only(self):
        data = board(asked(5, f"PLEASE LAND fix/a @ {MID}"), planned(3, "p", ("fix/a", MID), bake=True, window="13:00"))
        self.assertEqual(status_board.queue(data, NOW)["waiting"], [])
        text, page = status_board.render(data, NOW), status_page.landing_queue(data, NOW)
        for shown in (text, page):
            for expected in ("p · bake · 13:00 · 1 branch", "Caves", f"tip moved since: {TIP[:10]} (+1)"):
                self.assertIn(expected, shown)
        self.assertGreater(page.index("p · bake · 13:00"), page.index("Next bake · 1"))
        plain = status_page.landing_queue(board(planned(3, "q", ("fix/a", MID))), NOW)
        self.assertLess(plain.index("q · no bake"), plain.index('id="bake-queue"'))
        self.assertIn("No bake package planned yet", plain)

    def test_a_planned_branch_shows_a_withdrawn_or_blocked_request(self):
        request, package = asked(5, f"PLEASE LAND fix/a @ {TIP}"), planned(4, "p", ("fix/a", TIP))
        for said, expected in ((asked(3, f"WITHDRAW fix/a @ {TIP}", name="Bake"), "withdrawn by Bake"),
                               (event("message_state", 3, of="m5", state="blocked"), "request blocked")):
            self.assertIn(expected, status_board.render(board(request, package, said), NOW))
        leave = asked(5, f"Please leave fix/a @ {TIP} OUT")
        self.assertIn("request blocked", status_board.render(board(leave, package, event("message_state", 3, of="m5", state="blocked")), NOW))

    def test_the_bake_label_is_that_of_the_commit_taken(self):
        data = board(planned(4, "p", ("fix/a", MID)), landing_kinds={"fix/a": {"kind": "needs bake", "label": "needs bake", "bake": True, "sha": TIP}})
        self.assertNotIn("needs bake", status_board.render(data, NOW))
        with unittest.mock.patch.object(status_board.landing_kind, "of_branch", side_effect=lambda root, sha, name: {"kind": sha}):
            self.assertEqual(status_board.landing_kinds(ROOT, data)["fix/a"], {"kind": MID, "sha": MID})

    def test_the_command_pins_commits_and_only_the_coordinator_plans(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)

            def git(*words: str) -> str:
                return subprocess.run(["git", "-c", "user.email=t@t", "-c", "user.name=t", *words], cwd=root, check=True,
                                      capture_output=True, text=True).stdout.strip()
            git("init", "-q", "-b", "main")
            git("commit", "-q", "--allow-empty", "-m", "base")
            git("update-ref", "refs/remotes/origin/main", "HEAD")
            base = git("rev-parse", "HEAD")
            git("commit", "-q", "--allow-empty", "-m", "work")
            git("update-ref", "refs/remotes/origin/fix/a", "HEAD")
            tip, events = git("rev-parse", "HEAD"), [event("hello", 9, session="lead", role="coordinator")]

            def write(kind, fields, root):
                events.append(event(kind, 1, **fields(events)))
                return events[-1]

            def plan(words: list[str], **named) -> dict:
                return status_landings.set_plan(named, words, root, write)

            with patch_status_env(INDEMMA_SESSION_ID="lead"):
                self.assertEqual(plan(["p", f"fix/a@{tip[:10]}"], bake=True)["entries"][0]["sha"], tip)
                again = plan(["p"], window="13:00")
                self.assertEqual((again["entries"][0]["sha"], again["bake"], again["window"]), (tip, True, "13:00"))
                for words in (["p", f"fix/a@{base}"], ["p", "fix/none"], ["fix/a"], ["q"]):
                    with self.assertRaises(ValueError):
                        plan(words)
                for words, named in ((["p", "fix/none"], {"drop": True}), ([], {"drop": True}), (["p"], {"order": "first"}),
                                     (["p"], {"order": True}), (["q", "fix/a"], {}), (["p"], {"windw": "13:00"})):
                    with self.assertRaises(ValueError, msg=str(named)):
                        plan(words, **named)
                self.assertEqual(plan(["p", "fix/a"], drop=True)["drop"], True)
                self.assertEqual(status_landings.set_gate({"why": "bake", "send": "SHA"}, "closed", root, write)["state"], "closed")
            with patch_status_env(INDEMMA_SESSION_ID="worker"), self.assertRaises(ValueError):
                plan(["p", "fix/a"])

    def test_collect_reads_the_unlanded_commits_and_the_landed_plan(self):
        with tempfile.TemporaryDirectory() as tmp:
            def git(*words: str) -> str:
                return subprocess.run(["git", "-c", "user.email=t@t", "-c", "user.name=t", *words], cwd=tmp, check=True,
                                      capture_output=True, text=True).stdout.strip()
            git("init", "-q", "-b", "work")
            shas = []
            for name in ("landed", "waiting"):
                git("commit", "-q", "--allow-empty", "-m", name)
                shas.append(git("rev-parse", "HEAD"))
            git("update-ref", "refs/remotes/origin/main", shas[0])
            git("update-ref", "refs/remotes/origin/fix/a", shas[1])
            unlanded = status_board.unlanded_at(tmp)
            self.assertEqual(unlanded, {shas[1]: [shas[0]]})
            said = planned(3, "p", ("fix/l", shas[0]), ("fix/a", shas[1]), ("fix/gone", OTHER))
            data = {"events": [said], "branches": [branch("fix/a", shas[1])], "unlanded": unlanded}
            self.assertEqual(status_board.landed_of(tmp, status_landings.commits_to_check(data)), [shas[0]])


class NotHandedOver(unittest.TestCase):
    def test_recent_branches_nobody_handed_over_are_listed_with_their_owner(self):
        machines = [{"machine": "one", "at": ago(0), "worktrees": [{"name": "caves-tree", "branch": "fix/a"}]}]
        data = board(event("stage", 4, branch="fix/b", session="s2", name="Bake"), machines=machines,
                     branches=(("fix/a", TIP), ("fix/b", OTHER), ("fix/old", BASE, 60)), local_branches=[branch("fix/here", BASE, 1)])
        left = {one["branch"]: " · ".join(status_board.place_bits(one, NOW)) for one in status_board.named_places(data, NOW)["not handed over"]}
        self.assertEqual(sorted(left), ["fix/a", "fix/b", "fix/here"])
        self.assertEqual(left["fix/a"], "caves-tree · 3 commits · 5 h old")
        self.assertIn("Bake", left["fix/b"])
        self.assertIn("not pushed", left["fix/here"])
        self.assertIn("and 1 older", status_board.render(data, NOW))
        self.assertIn("and 1 older", status_page.landing_queue(data, NOW))

    def test_a_tip_inside_a_taken_commit_is_named_there(self):
        slices = (("fix/a", TIP), ("fix/part", OLD))
        for taken in (asked(3, f"PLEASE LAND fix/a @ {MID}"), planned(3, "p", ("fix/a", MID))):
            data = board(taken, branches=slices)
            self.assertEqual(status_board.where(data, NOW)["not handed over"], [])
            self.assertIn("inside fix/a: fix/part", status_board.render(data, NOW))
        behind = places(asked(3, f"PLEASE LAND fix/a @ {OLD}"), branches=(("fix/a", TIP), ("fix/part", MID)))
        self.assertEqual(behind["fix/part"]["state"], "not handed over")


class Gate(unittest.TestCase):
    def test_the_line_shows_the_coordinators_last_word_and_what_runs(self):
        self.assertIn("not set by the coordinator", status_landings.gate_line(board(), NOW))
        said = [event("landings", hours, state=state, why=why, send="branch @ SHA")
                for hours, state, why in ((5, "open", "all quiet"), (2, "closed", "gate <freeze>"))]
        data = board(*said, event("package", 1, package="p", branches=["fix/a"], step="STARTED p"))
        line = status_landings.gate_line(data, NOW)
        self.assertTrue(line.startswith("Landings closed · gate <freeze> · running p · next bake window "))
        self.assertTrue(line.endswith("send: branch @ SHA"))
        self.assertIn(line, status_board.render(data, NOW))
        self.assertIn("gate &lt;freeze&gt;", status_page.landing_queue(data, NOW))


if __name__ == "__main__":
    unittest.main()
