"""Hand-overs that travel together stand in one package row (tools/status_packages.py), and what main holds waits no more."""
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
import status_overview  # noqa: E402
import status_packages  # noqa: E402
import status_page  # noqa: E402

from tests.test_status_landings import BASE, MID, NOW, OLD, OTHER, TIP, asked, board, event, planned  # noqa: E402

HAND_A, HAND_B = asked(5, f"PLEASE LAND fix/a @ {OLD}"), asked(3, f"PLEASE LAND fix/b @ {MID}")
STACK = (("fix/a", OLD), ("fix/b", MID))


def rows(data: dict) -> dict[str, list[str]]:
    found = status_board.queue(data, NOW)
    return {one["branches"][0]: [member["branch"] for member in one["members"]]
            for part in status_board.WAITING_PARTS for one in found[part]}


class Rows(unittest.TestCase):
    def test_a_hand_over_inside_another_stands_under_it_on_both_boards(self):
        data = board(HAND_A, HAND_B, branches=STACK)
        self.assertEqual(rows(data), {"fix/b": ["fix/a"]})
        text, page = status_board.render(data, NOW), status_page.landing_queue(data, NOW)
        self.assertIn("package with 1 hand-over inside", text)
        self.assertIn(f"with fix/a @ {OLD[:10]}", text)
        self.assertIn("In this package · 1", page)
        self.assertIn("Waiting to land · 1", page)

    def test_a_chain_of_three_is_one_flat_package(self):
        data = board(HAND_A, HAND_B, asked(1, f"PLEASE LAND fix/top @ {TIP}"), branches=(*STACK, ("fix/top", TIP)))
        self.assertEqual({name: sorted(members) for name, members in rows(data).items()}, {"fix/top": ["fix/a", "fix/b"]})

    def test_the_same_commit_handed_over_twice_is_one_row(self):
        data = board(asked(5, f"PLEASE LAND fix/a @ {TIP}"), asked(3, f"PLEASE LAND fix/b @ {TIP}"), branches=(("fix/a", TIP), ("fix/b", TIP)))
        self.assertEqual(rows(data), {"fix/a": ["fix/b"]})

    def test_the_same_content_groups_and_other_work_does_not(self):
        requests = asked(5, f"PLEASE LAND fix/a @ {OTHER}"), asked(3, f"PLEASE LAND fix/b @ {TIP}")
        branches = (("fix/a", OTHER), ("fix/b", TIP))
        self.assertEqual(rows(board(*requests, branches=branches)), {"fix/a": [], "fix/b": []})
        self.assertEqual(rows(board(*requests, branches=branches, contents={OTHER: [TIP]})), {"fix/b": ["fix/a"]})

    def test_a_newer_commit_the_package_lacks_keeps_its_own_row(self):
        data = board(asked(5, f"PLEASE LAND fix/a @ {TIP}"), HAND_B, branches=(("fix/a", TIP), ("fix/b", MID)))
        self.assertEqual(rows(data), {"fix/a": ["fix/b"]})

    def test_a_joining_branch_with_two_hand_overs_is_a_package_before_its_hand_over(self):
        data = board(HAND_A, HAND_B, branches=(("fix/a", OLD), ("fix/b", MID), ("integration/x", TIP)))
        self.assertEqual({name: sorted(members) for name, members in rows(data).items()}, {"integration/x": ["fix/a", "fix/b"]})
        self.assertIn("being joined, not handed over integration/x", status_board.render(data, NOW))
        self.assertEqual([one["branch"] for one in status_board.where(data, NOW)["not handed over"]], [])
        self.assertEqual(status_board.queue(data, NOW)["waiting"][0]["hours"], 5)

    def test_one_hand_over_an_old_or_a_plain_branch_makes_no_joining_package(self):
        self.assertEqual(rows(board(HAND_A, branches=(("fix/a", OLD), ("integration/x", TIP)))), {"fix/a": []})
        for other in (("integration/x", TIP, 60), ("probe/x", TIP)):
            self.assertEqual(rows(board(HAND_A, HAND_B, branches=(*STACK, other))), {"fix/b": ["fix/a"]}, other)

    def test_a_planned_package_takes_the_hand_overs_its_commits_hold(self):
        data = board(HAND_A, HAND_B, planned(2, "p", ("fix/top", TIP), bake=True), branches=(*STACK, ("fix/top", TIP)))
        self.assertEqual(rows(data), {})
        package = status_board.where(data, NOW)["plan"][0]
        self.assertEqual(sorted(one["branch"] for one in package["members"]), ["fix/a", "fix/b"])
        for shown in (status_board.render(data, NOW), status_page.landing_queue(data, NOW)):
            self.assertIn("p · bake · 3 branches", shown)
            self.assertIn("fix/a", shown)

    def test_a_package_row_keeps_the_tickets_and_the_kind_of_each(self):
        kinds = {"fix/a": {"kind": "docs", "label": "docs only", "bake": False, "sha": OLD},
                 "fix/b": {"kind": "needs bake", "label": "needs bake", "bake": True, "sha": MID}}
        data = board(HAND_A, HAND_B, event("gate", 6, branch="fix/a", ticket="FIX.1"), event("gate", 6, branch="fix/b", ticket="FIX.2"),
                     branches=STACK, landing_kinds=kinds)
        found = status_board.queue(data, NOW)
        self.assertEqual(found["waiting"], [])
        self.assertEqual(sorted(found[status_board.BAKE_PART][0]["tickets"]), ["FIX.1", "FIX.2"])
        self.assertIn(f"with fix/a @ {OLD[:10]} · docs only", status_board.render(data, NOW))


class Landing(unittest.TestCase):
    def test_a_running_package_is_one_row_with_its_branches_and_step(self):
        steps = [event("package", hours, package="p", branches=["fix/b"], step=step)
                 for hours, step in ((2, "STARTED p"), (1, "land.sh --gate --bake"))]
        data = board(HAND_A, asked(4, f"PLEASE LAND fix/b @ {MID}"), *steps, branches=STACK)
        self.assertEqual(rows(data), {})
        for shown in (status_board.render(data, NOW), status_page.landing_queue(data, NOW)):
            self.assertIn("p · bake · 2 branches · running 2 h · land.sh --gate --bake", shown)
            self.assertIn("fix/a", shown)

    def test_a_landed_package_runs_no_more_whatever_it_says_after(self):
        steps = [event("package", hours, package="p", branches=["fix/a"], step=step)
                 for hours, step in ((3, "STARTED p"), (2, "LANDED abc"), (1.9, "could not read the landing queue"))]
        self.assertEqual(status_landings.running(steps, NOW), {})
        self.assertEqual(list(status_landings.running([*steps, event("package", 1, package="p", step="STARTED p")], NOW)), ["p"])

    def test_a_hand_over_on_main_by_content_leaves_waiting_and_the_plan(self):
        for taken in (asked(5, f"PLEASE LAND fix/a @ {TIP}"), planned(5, "p", ("fix/a", TIP))):
            data = board(taken, landed=[TIP])
            self.assertEqual((rows(data), status_board.where(data, NOW)["plan"]), ({}, []))
            self.assertIn("already on main, a merge changes nothing: fix/a", status_board.render(data, NOW))
            self.assertNotIn("fix/a", [one["branch"] for one in status_board.where(data, NOW)["not handed over"]])


    def test_a_landed_newer_commit_retires_the_older_hand_over_of_its_branch(self):
        older, newer = asked(5, f"PLEASE LAND fix/a @ {MID}"), asked(3, f"PLEASE LAND fix/a @ {TIP}")
        for events in ((older, newer), (newer, asked(2, f"PLEASE LAND fix/a @ {MID}")), (older, newer, planned(2, "p", ("fix/a", MID)))):
            data = board(*events, landed=[TIP])
            self.assertEqual((rows(data), status_board.where(data, NOW)["plan"]), ({}, []))
        rewritten = asked(5, f"PLEASE LAND fix/a @ {'f' * 40}")
        self.assertEqual(rows(board(rewritten, newer, landed=[TIP])), {})

    def test_a_landed_older_commit_leaves_the_newer_hand_over(self):
        newer = asked(5, f"PLEASE LAND fix/a @ {TIP}")
        for landed in (OLD, BASE):
            data = board(newer, asked(3, f"PLEASE LAND fix/a @ {landed}"), landed=[landed])
            self.assertEqual(rows(data), {"fix/a": []})


class Nesting(unittest.TestCase):
    def test_carriers_that_hold_each_other_in_a_ring_keep_one_root(self):
        ring = {("B", "C"), ("C", "A"), ("A", "B")}
        carriers = [status_packages.Carrier("handed over", name, (name,)) for name in "ABC"]
        inner = status_packages.Carrier("handed over", "E", ("E",))
        outer = status_packages.Carrier("handed over", "D", ("D",))
        within = status_packages.group(carriers, lambda tip, sha: (sha, tip) in ring, lambda sha: 1)
        self.assertEqual(within, {"B": "A", "C": "A"})
        more = ring | {("E", "B")}
        within = status_packages.group([*carriers, inner, outer], lambda tip, sha: (sha, tip) in more, lambda sha: 1)
        self.assertEqual(within, {"B": "A", "C": "A", "E": "A"})


class Overview(unittest.TestCase):
    def test_a_ticket_of_a_planned_package_or_a_hand_over_inside_it_waits_to_land(self):
        records = [{"id": ident, "kind": "fix", "status": "open", "title": ident, "path": "", "depends": [], "mentions": []}
                   for ident in ("FIX.1", "FIX.2")]
        data = board(HAND_A, planned(2, "p", ("fix/b", MID)), event("gate", 6, branch="fix/a", ticket="FIX.1"),
                     event("gate", 6, branch="fix/b", ticket="FIX.2"), branches=STACK, records=records)
        self.assertEqual(sorted((ident, one["state"]) for ident, one in status_overview.ticket_work(data, NOW).items()), [("FIX.1", "waiting to land"), ("FIX.2", "waiting to land")])


class Git(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.git("init", "-q", "-b", "main")
        self.base = self.commit("base", "base")
        self.git("update-ref", "refs/remotes/origin/main", self.base)

    def git(self, *words: str) -> str:
        return subprocess.run(["git", "-c", "user.email=t@t", "-c", "user.name=t", *words], cwd=self.root, check=True,
                              capture_output=True, text=True).stdout.strip()

    def commit(self, name: str, text: str) -> str:
        (self.root / name).write_text(text + "\n")
        self.git("add", name)
        self.git("commit", "-q", "-m", f"{name} {text}")
        return self.git("rev-parse", "HEAD")

    def branch(self, *files: tuple[str, str]) -> str:
        self.git("checkout", "-q", "--detach", self.base)
        return [self.commit(*one) for one in files][-1]

    def read(self, waiting: list[str], carriers: list[str]):
        return status_packages.read(self.root, waiting, carriers, lambda into, sha: False)

    def test_a_squashed_copy_is_held_and_other_content_is_not(self):
        one, two = self.branch(("a", "1"), ("a", "2")), self.branch(("a", "other"))
        joint = self.branch(("a", "2"), ("b", "1"))
        self.assertEqual(self.read([one, two], [one, two, joint]), ([], {one: [joint]}))

    def test_a_copy_on_main_is_landed_and_new_work_is_not(self):
        copied, waiting = self.branch(("a", "1")), self.branch(("a", "1"), ("b", "1"))
        self.git("update-ref", "refs/remotes/origin/main", self.branch(("a", "1"), ("c", "1")))
        self.assertEqual(self.read([copied, waiting], [copied, waiting]), ([copied], {}))

    def test_a_commit_that_is_not_here_is_neither(self):
        gone, joint = "f" * 40, self.branch(("a", "1"))
        self.assertEqual(self.read([gone], [gone, joint]), ([], {}))

    def test_answers_are_kept_until_a_commit_changes(self):
        one, joint = self.branch(("a", "1")), self.branch(("a", "1"), ("b", "1"))
        first = self.read([one], [joint])
        with unittest.mock.patch.object(status_packages, "merge_changes_nothing", side_effect=AssertionError("asked again")):
            self.assertEqual(self.read([one], [joint]), first)
        self.assertEqual(self.read([one], [joint, self.branch(("a", "1"), ("d", "1"))])[1][one][0], joint)


if __name__ == "__main__":
    unittest.main()
