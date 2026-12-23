"""tools/project_audit.py's local Markdown link check: missing targets are reported, URLs, anchors, code and
archive pointers are not, and the standing reference documents have no broken link. Its stale-citation check: a
missing `docs/….md` named in src, tools or tests is reported, archive pointers, archived folders and the exemption
list are not, the repository has none, and every exemption is still needed."""
# preflight: change-only
# guards: docs/*.md src/*.gd bake/*.py tools/*.py tests/*.py
import fnmatch
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import project_audit  # noqa: E402


def write(root: Path, rel: str, text: str) -> None:
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


class BrokenLinksTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def check(self, files):
        return project_audit.broken_links(self.root, files)

    def test_missing_and_present_targets(self):
        write(self.root, "docs/a.md", "[ok](b.md) [gone](missing.md#x) [up](../src/x.gd) [dir](sub/)\n")
        write(self.root, "docs/b.md", "text\n")
        write(self.root, "src/x.gd", "")
        (self.root / "docs/sub").mkdir()
        found = self.check(["docs/a.md", "docs/b.md"])
        self.assertEqual([(m["file"], m["line"], m["target"]) for m in found], [("docs/a.md", 1, "missing.md#x")])

    def test_anchor_url_code_and_archive_are_not_links_to_check(self):
        write(self.root, "a.md", "\n".join([
            "[here](#section) [web](https://example.com/x.md) [mail](mailto:a@b.c)",
            "`[inline](nowhere.md)` and [titled](real.md \"Title\")",
            "```",
            "[fenced](nowhere.md)",
            "```",
            "[pointer](archive: tasks/x/TASK.md)",
            "[abs](/real.md)",
        ]))
        write(self.root, "real.md", "")
        self.assertEqual(self.check(["a.md"]), [])

    def test_history_is_not_read_and_non_markdown_is_skipped(self):
        write(self.root, "docs/history/old.md", "[gone](missing.md)\n")
        write(self.root, "notes.txt", "[gone](missing.md)\n")
        self.assertEqual(self.check(["docs/history/old.md", "notes.txt", "absent.md"]), [])


class StaleCitationsTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)
        write(self.root, "docs/current/here.md", "")

    def check(self, files):
        return [(m["file"], m["line"], m["cites"]) for m in project_audit.stale_citations(self.root, files)]

    def test_missing_doc_is_reported_and_present_one_is_not(self):
        write(self.root, "src/a.gd", "# see docs/current/here.md\n# and docs/gone-design.md, \"Section\"\n")
        self.assertEqual(self.check(["src/a.gd"]), [("src/a.gd", 2, "docs/gone-design.md")])

    def test_archive_pointers_archived_folders_and_other_areas_are_not_checked(self):
        write(self.root, "tools/b.py", "\n".join([
            "# git show docs-archive-d6:docs/gone-design.md",
            "# res://docs/gone.md and indemma/docs/gone.md",
            "# docs/tasks/old-task/TASK.md, docs/history/old.md, docs/readings-proposals/x.md",
        ]))
        write(self.root, "data/c.json", '{"why": "docs/gone-design.md"}\n')
        write(self.root, "README.md", "docs/gone-design.md\n")
        self.assertEqual(self.check(["tools/b.py", "data/c.json", "README.md"]), [])

    def test_exemption_is_by_file_and_cited_path(self):
        write(self.root, "bake/surface/surface_outputs.py", "STAMP = 'docs/world-surface.md'\n# docs/ledge-design.md\n")
        self.assertEqual(self.check(["bake/surface/surface_outputs.py"]), [("bake/surface/surface_outputs.py", 2, "docs/ledge-design.md")])

    def test_binary_files_are_skipped(self):
        path = self.root / "tests/x.bin"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b"\0docs/gone.md")
        self.assertEqual(self.check(["tests/x.bin"]), [])


class DocPathsTest(unittest.TestCase):
    """AGT.4: named paths, /home/ hits, the ratchet and front matter, on made-up trees."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def test_named_path_missing_is_reported_with_file_and_line(self):
        write(self.root, "data/overlays/layout_hand.json", "{}")
        write(self.root, "docs/current/a.md", "ok `data/overlays/layout_hand.json` and\nbad `data/overlays/spaces.json:12` here\n")
        found = project_audit.named_paths(self.root, ["docs/current/a.md"])
        self.assertEqual([(f["file"], f["line"], f["path"]) for f in found],
                         [("docs/current/a.md", 2, "data/overlays/spaces.json")])

    def test_ignored_archive_placeholder_and_unlisted_docs_are_not_reported(self):
        write(self.root, "docs/current/a.md", "\n".join([
            "`data/world/made.json` (generated)", "archive: tasks/x/TASK.md (docs-archive-d6)",
            "`tests/test_<tool>.py` `data/*.json` `tools/x.py --flag` `docs/gone.md`"]))
        write(self.root, "docs/specs/b.md", "`src/gone.gd`\n")
        found = project_audit.named_paths(self.root, ["docs/current/a.md", "docs/specs/b.md"],
                                          lambda paths: {p for p in paths if p == "data/world/made.json"})
        self.assertEqual([f["path"] for f in found], ["tools/x.py", "docs/gone.md"])

    def test_home_hits_count_per_file_under_docs(self):
        home = "/ho" + "me"
        write(self.root, "docs/current/a.md", home + "/db/x and " + home + "/aza/y\n")
        write(self.root, "docs/history/w/run.sh", "W=" + home + "/aza/x\n")
        write(self.root, "docs/tasks/w/run.sh", "W=" + home + "/aza/x\n")
        write(self.root, "src/a.gd", "# " + home + "/db\n")
        write(self.root, "docs/current/clean.md", "~/mume/x\n")
        files = ["docs/current/a.md", "docs/history/w/run.sh", "docs/tasks/w/run.sh", "src/a.gd", "docs/current/clean.md"]
        self.assertEqual(project_audit.home_hits(self.root, files), {"docs/current/a.md": 2, "docs/history/w/run.sh": 1})

    def test_ratchet_fails_only_when_a_count_rises(self):
        counts = {"a.md": 2, "b.md": 1, "new.md": 1}
        allowed = {"a.md": 3, "b.md": 1}
        self.assertEqual(project_audit.ratchet_violations(counts, allowed),
                         [{"file": "new.md", "count": 1, "allowed": 0}])
        self.assertEqual(project_audit.ratchet_violations({"a.md": 4}, allowed),
                         [{"file": "a.md", "count": 4, "allowed": 3}])

    def test_front_matter_is_required_for_reference_docs_and_design_is_not_citable(self):
        good = "---\nstatus: current\nchecked: 2026-10-30\n---\n# x\n"
        write(self.root, "docs/current/ok.md", good)
        write(self.root, "docs/current/none.md", "# x\n")
        write(self.root, "docs/manual/bad.md", "---\nstatus: soon\nchecked: yesterday\n---\n")
        write(self.root, "docs/other/plan.md", "---\nstatus: design\nchecked: 2026-10-30\n---\n")
        write(self.root, "docs/other/free.md", "# no front matter, not a reference doc\n")
        write(self.root, "src/a.gd", "# see docs/other/plan.md\n")
        files = ["docs/current/ok.md", "docs/current/none.md", "docs/manual/bad.md", "docs/other/plan.md",
                 "docs/other/free.md"]
        problems = project_audit.front_matter_problems(self.root, files, ["src/a.gd"])
        self.assertEqual(sorted((p["file"], p["problem"][:6]) for p in problems),
                         [("docs/current/none.md", "checke"), ("docs/current/none.md", "status"),
                          ("docs/manual/bad.md", "checke"), ("docs/manual/bad.md", "status"),
                          ("src/a.gd", "line 1")])


class TicketsAreNotAuditedTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)
        home = "/ho" + "me"
        self.body = "path " + home + "/aza/x and [gone](missing.md) and `src/gone.gd`\n"
        write(self.root, "docs/tasks/backlog/FIX.1.md", self.body)
        write(self.root, "docs/current/page.md", self.body)
        self.files = ["docs/tasks/backlog/FIX.1.md", "docs/current/page.md"]

    def test_a_ticket_with_a_machine_path_and_a_dead_link_passes(self):
        self.assertEqual(project_audit.home_hits(self.root, self.files), {"docs/current/page.md": 1})
        self.assertEqual([m["file"] for m in project_audit.broken_links(self.root, self.files)], ["docs/current/page.md"])
        self.assertEqual({m["file"] for m in project_audit.named_paths(self.root, self.files)}, {"docs/current/page.md"})
        self.assertEqual(project_audit.citation_problems(self.root, self.files), [])

    def test_the_repository_ratchet_names_no_ticket(self):
        for key, counts in project_audit.load_ratchet().items():
            self.assertEqual([f for f in counts if f.startswith(project_audit.TICKET_AREA)], [], key)


class RuleCitationsTest(unittest.TestCase):
    """AGT.3: a section citation names an existing heading of an existing file; a sentence stands in one entry doc."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)
        write(self.root, "AGENTS.md", "# Rules\n\n## Verify\n\ntext\n\n```\n## Not a heading\n```\n")
        write(self.root, "docs/manual/landing.md", "# Landing\n\n## Worktree routine\n")

    def problems(self, files):
        return [(m["file"], m["line"], m["cites"], m["why"]) for m in project_audit.citation_problems(self.root, files)]

    def test_a_section_the_file_does_not_have_fails_and_an_existing_heading_passes(self):
        write(self.root, "tools/a.sh", "# AGENTS.md \u00a7Git\n# AGENTS.md \"Verify\"\n# (AGENTS.md, Verify)\n# (AGENTS.md, Git)\n")
        self.assertEqual(self.problems(["AGENTS.md", "tools/a.sh"]),
                         [("tools/a.sh", 1, "AGENTS.md Git", "no such heading"),
                          ("tools/a.sh", 4, "AGENTS.md, Git", "no such heading")])

    def test_a_heading_inside_a_code_fence_is_not_a_heading(self):
        write(self.root, "tools/a.sh", "# AGENTS.md \"Not a heading\"\n")
        self.assertEqual(len(self.problems(["AGENTS.md", "tools/a.sh"])), 1)

    def test_a_file_by_path_or_unique_basename_resolves_and_a_missing_one_does_not(self):
        write(self.root, "tools/a.sh", "# docs/manual/landing.md \u00a7Worktree routine\n# landing.md \"worktree\"\n#\n# gone.md \"X\"\n")
        self.assertEqual(self.problems(["AGENTS.md", "docs/manual/landing.md", "tools/a.sh"]),
                         [("tools/a.sh", 4, "gone.md", "no such file")])

    def test_a_bare_md_name_in_an_entry_doc_must_exist(self):
        write(self.root, "docs/agent-workflow.md", "See `landing.md` and gone-notes.md.\n")
        self.assertEqual(self.problems(["AGENTS.md", "docs/manual/landing.md", "docs/agent-workflow.md"]),
                         [("docs/agent-workflow.md", 1, "gone-notes.md", "no such file")])

    def test_a_sentence_in_two_entry_docs_is_reported_with_both_places(self):
        said = "Only the designated integrator lands and pushes main, everyone else pushes a branch and reports."
        write(self.root, "AGENTS.md", f"# A\n\n- {said}\n- Short one.\n")
        write(self.root, "docs/manual/landing.md", f"# L\n\nBefore this. {said}\n")
        write(self.root, "docs/agent-workflow.md", "# W\n\nSomething else entirely, long enough to be a sentence of its own here.\n")
        found = project_audit.repeated_sentences(self.root, ["AGENTS.md", "docs/manual/landing.md", "docs/agent-workflow.md"])
        self.assertEqual([r["files"] for r in found], [["AGENTS.md", "docs/manual/landing.md"]])

    def test_the_repository_has_no_rule_citation_in_the_docs_and_none_rises_in_code(self):
        tracked = project_audit.tracked_files()
        found = project_audit.citation_problems(ROOT, tracked)
        self.assertEqual([m for m in found if not m["file"].startswith(("src/", "bake/", "tools/", "tests/"))], [])
        counts = {}
        for m in found:
            counts[m["file"]] = counts.get(m["file"], 0) + 1
        self.assertEqual(project_audit.ratchet_violations(counts, project_audit.load_ratchet()["citations"]), [])
        self.assertEqual(project_audit.repeated_sentences(ROOT, tracked), [])
        stale = [f for f, n in project_audit.load_ratchet()["citations"].items() if counts.get(f, 0) < n]
        self.assertEqual(stale, [], "lower the citations ratchet: tools/project_audit.py --lower-ratchet")


class StandingDocumentsTest(unittest.TestCase):
    def tracked(self):
        return project_audit.tracked_files()

    def test_code_cites_no_missing_doc(self):
        self.assertEqual(project_audit.stale_citations(ROOT, self.tracked()), [])

    def test_every_exemption_is_still_needed(self):
        exempt = project_audit.CITE_EXEMPT
        try:
            project_audit.CITE_EXEMPT = ()
            found = project_audit.stale_citations(ROOT, self.tracked())
        finally:
            project_audit.CITE_EXEMPT = exempt
        unused = [(f, p) for f, p in exempt
                  if not any(fnmatch.fnmatchcase(m["file"], f) and fnmatch.fnmatchcase(m["cites"], p) for m in found)]
        self.assertEqual(unused, [])

    def test_reference_docs_name_only_files_that_exist_and_no_home_count_rises(self):
        report = project_audit.inventory()
        self.assertEqual(report["ratchet_violations"], {"home": [], "missing": [], "citations": []})
        self.assertEqual(report["front_matter_problems"], [])
        for rel in project_audit.load_ratchet()["home"]:
            self.assertFalse(rel.startswith(project_audit.REFERENCE_DOCS), rel)

    def test_ratchet_has_no_stale_entry(self):
        ratchet = project_audit.load_ratchet()
        report = project_audit.inventory()
        missing = {}
        for m in report["missing_named_paths"]:
            missing[m["file"]] = missing.get(m["file"], 0) + 1
        for key, counts in (("home", report["home_hits"]), ("missing", missing)):
            lower = [f for f, n in ratchet[key].items() if counts.get(f, 0) < n]
            self.assertEqual(lower, [], f"lower the {key} ratchet: tools/project_audit.py --lower-ratchet")

    def test_reference_documents_have_no_broken_link(self):
        wanted = [p for p in self.tracked() if p.endswith(".md") and (
            p in ("AGENTS.md", "CLAUDE.md", "README.md", "docs/README.md", "docs/project-index.md",
                  "docs/agent-workflow.md")
            or p.startswith(("docs/contracts/", "docs/decisions/", "docs/specs/", "docs/current/")))]
        self.assertTrue(wanted)
        self.assertEqual(project_audit.broken_links(ROOT, wanted), [])


class ProbeTicketsTest(unittest.TestCase):
    """AGT.8: a tools/ probe, census or study names its ticket (or `# tool`) in its first lines."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def files(self):
        return ["tools/a_probe.gd", "tools/b_census.py", "tools/c_study.py", "tools/d_probe.gd", "tools/plain.py",
                "tools/sub/e_probe.gd"]

    def test_missing_and_finished_are_reported(self):
        write(self.root, "tools/a_probe.gd", "# ticket: FIX.12\nextends SceneTree\n")
        write(self.root, "tools/b_census.py", "#!/usr/bin/env python3\n# ticket: FEAT.3 FEAT.4\n\"\"\"x\"\"\"\n")
        write(self.root, "tools/c_study.py", "\"\"\"no ticket\"\"\"\n")
        write(self.root, "tools/d_probe.gd", "# tool\nextends SceneTree\n")
        write(self.root, "tools/plain.py", "x = 1\n")
        write(self.root, "tools/sub/e_probe.gd", "extends SceneTree\n")
        found = project_audit.probe_tickets(self.root, self.files(), {"FIX.12", "FEAT.3"})
        self.assertEqual(found["missing"], ["tools/c_study.py"])
        self.assertEqual(found["finished"], [{"path": "tools/a_probe.gd", "tickets": ["FIX.12"]}])

    def test_the_repository_probes_are_listed(self):
        files = [p for p in project_audit.git("ls-files").decode().split("\n") if p]
        found = project_audit.probe_tickets(project_audit.ROOT, files)
        self.assertIsInstance(found["missing"], list)


if __name__ == "__main__":
    unittest.main()
