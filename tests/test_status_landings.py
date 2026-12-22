"""Where an unlanded branch is (tools/status_landings.py): the coordinator's plan, the requests that name a commit, and
the branches nobody handed over."""
import datetime
import subprocess
import sys
import tempfile
import unittest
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
    return {"main": "abc", "notes": [], "records": [], "goals": "", "machines": [], "unlanded": GRAPH, "landed_plan": [],
            "branches": [branch(*one) for one in branches], "events": sorted(events, key=lambda one: one["at"]), **more}


def places(*events: dict, **more) -> dict:
    return status_board.where(board(*events, **more), NOW)["places"]


class Requests(unittest.TestCase):
    def state(self, *events: dict, name: str = "fix/a", **more) -> tuple[str, str]:
        one = places(*events, **more)[name]
        return one["state"], one["sha"]

    def test_a_request_counts_by_branch_and_commit_whatever_its_words(self):
        for text in (f"A) fix/a @ {TIP}. FIX.1, reviewed, no bake.", f"Ready: origin/fix/a, its tip is {TIP[:10]} (reviewed)",
                     f"{TIP[:7]} on `fix/a` can go"):
            self.assertEqual(self.state(asked(3, text)), ("handed over", TIP), text)

    def test_no_commit_no_other_branch_and_no_other_receiver_is_a_hand_over(self):
        for request in (asked(3, "PLEASE LAND fix/a, it is ready"), asked(3, f"fix/a @ {OTHER}"), asked(3, f"fix/a-b @ {TIP}"),
                        asked(3, f"fix/a @ {TIP}", to="Shaders"), asked(3, f"fix/a @ {TIP} is not ready yet", request=False)):
            self.assertEqual(self.state(request)[0], "not handed over", request["text"])

    def test_please_land_is_a_request_without_the_flag(self):
        self.assertEqual(self.state(asked(3, f"PLEASE LAND fix/a @ {TIP}", request=False)), ("handed over", TIP))

    def test_the_session_that_coordinates_receives_requests(self):
        hello = event("hello", 9, session="lead", role="coordinator")
        self.assertEqual(self.state(hello, asked(3, f"fix/a @ {TIP}", to="lead"))[0], "handed over")

    def test_a_newer_commit_replaces_the_older_one_and_never_the_reverse(self):
        first, second = asked(5, f"fix/a @ {MID}"), asked(3, f"take fix/a @ {TIP} instead")
        self.assertEqual(self.state(first, second), ("handed over", TIP))
        self.assertEqual(self.state(first, asked(3, f"fix/a @ {OLD} was the first part")), ("handed over", MID))
        closed = event("message_state", 2, of="m3", state="done")
        self.assertEqual(self.state(first, second, closed)[0], "not handed over")

    def test_a_tip_that_moved_is_said_with_the_commits_after_it(self):
        one = places(asked(3, f"fix/a @ {OLD}"))["fix/a"]
        self.assertEqual(status_landings.moved(one), f"tip moved since: {TIP[:10]} (+2)")

    def test_a_branch_named_only_as_the_base_is_not_handed_over(self):
        stacked = (("fix/a", MID), ("fix/top", TIP))
        found = places(asked(3, f"fix/top builds on fix/a @ {MID}"), branches=stacked)
        self.assertEqual((found["fix/a"]["state"], found["fix/top"]["state"]), ("handed over", "not handed over"))

    def test_withdraw_takes_a_hand_over_back(self):
        request = asked(5, f"fix/a @ {TIP}")
        self.assertEqual(self.state(request, asked(3, f"WITHDRAW fix/a @ {TIP}: it overlaps", request=False))[0], "not handed over")
        self.assertEqual(self.state(request, asked(3, f"WITHDRAW fix/a @ {TIP}"), asked(1, f"fix/a @ {TIP}"))[0], "handed over")

    def test_a_failed_package_gives_its_branches_back(self):
        request, started = asked(5, f"fix/a @ {TIP}"), event("package", 2, package="p", branches=["fix/a"], step="STARTED p")
        self.assertEqual(self.state(request, started)[0], "in a package")
        self.assertEqual(self.state(request, started, event("package", 1, package="p", branches=["fix/a"], step="FAILED: gate"))[0], "handed over")

    def test_a_branch_inside_a_running_prep_branch_is_in_that_package(self):
        started = event("package", 1, package="p", branches=["prep/x"], step="STARTED p")
        found = places(asked(5, f"fix/a @ {MID}"), started, branches=(("fix/a", MID), ("prep/x", TIP)))
        self.assertEqual((found["fix/a"]["state"], found["fix/a"]["package"]), ("in a package", "p"))


class Plan(unittest.TestCase):
    def test_a_landed_branch_leaves_the_plan_and_an_empty_package_goes(self):
        said = planned(3, "p", ("fix/a", TIP), ("fix/b", OTHER))
        rows = lambda landed: [[one["branch"] for one in package["rows"]]
                               for package in status_board.where(board(said, landed_plan=landed), NOW)["plan"]]
        self.assertEqual((rows([]), rows([TIP]), rows([TIP, OTHER])), ([["fix/a", "fix/b"]], [["fix/b"]], []))

    def test_packages_keep_their_order_the_last_word_wins_and_a_drop_ends_it(self):
        first, second = planned(5, "one", ("fix/a", TIP), order=2), planned(4, "two", ("fix/b", OTHER), order=1)
        self.assertEqual([package["package"] for package in status_landings.plan([first, second])], ["two", "one"])
        changed = planned(3, "two", ("fix/a", MID), order=3)
        self.assertEqual([package["entries"][0]["sha"] for package in status_landings.plan([first, second, changed])], [TIP, MID])
        self.assertEqual([p["package"] for p in status_landings.plan([first, second, event("plan", 1, package="one", drop=True)])], ["two"])

    def test_a_planned_branch_waits_in_one_place_only(self):
        data = board(asked(5, f"fix/a @ {MID}"), planned(3, "p", ("fix/a", MID), bake=True, window="13:00"))
        self.assertEqual(status_board.queue(data, NOW)["waiting"], [])
        text, page = status_board.render(data, NOW), status_page.glass(data, NOW)
        for shown in (text, page):
            for expected in ("p · bake · 13:00 · 1 branch", "Caves", f"tip moved since: {TIP[:10]} (+1)"):
                self.assertIn(expected, shown)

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
                self.assertEqual(plan(["p", f"fix/a@{tip[:10]}"], bake=True)["entries"], [{"branch": "fix/a", "sha": tip}])
                again = plan(["p"], window="13:00")
                self.assertEqual((again["entries"][0]["sha"], again["bake"], again["window"]), (tip, True, "13:00"))
                for words in (["p", f"fix/a@{base}"], ["p", "fix/none"], ["fix/a"], ["q"]):
                    with self.assertRaises(ValueError):
                        plan(words)
                with self.assertRaises(ValueError):
                    plan(["p", "fix/none"], drop=True)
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
            self.assertEqual(status_board.landed_plan(tmp, [said], unlanded), [shas[0]])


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

    def test_a_tip_inside_a_taken_commit_is_named_there(self):
        slices = (("fix/a", TIP), ("fix/part", OLD))
        for taken in (asked(3, f"fix/a @ {MID}"), planned(3, "p", ("fix/a", MID))):
            data = board(taken, branches=slices)
            self.assertEqual(status_board.where(data, NOW)["not handed over"], [])
            self.assertIn("inside fix/a: fix/part", status_board.render(data, NOW))
        behind = places(asked(3, f"fix/a @ {OLD}"), branches=(("fix/a", TIP), ("fix/part", MID)))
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
        self.assertIn("gate &lt;freeze&gt;", status_page.glass(data, NOW))


if __name__ == "__main__":
    unittest.main()
