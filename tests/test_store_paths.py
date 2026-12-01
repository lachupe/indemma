"""No data file and no tool names one machine's folders (the user, 2026-10-08: "Which catalogue paths do you mean?
Why are they laptop only? How to fix this and block from happening?").

The Meshy catalogues named their source models by the laptop's absolute paths (/home/db/mume/storage/meshy/...), and
the tools' store defaults were the same folders, so an import could be run again on the laptop only. Now a path in
data is relative to its store and tools/store_paths.py finds the store on whichever machine runs it. This module
keeps it so:

1. DATA. Every string value in data/**/*.json that is an absolute path of a home folder (^/home/, ^/Users/, ^~/,
   ^C:\\) fails, under whatever key, a new one included. The keys the catalogues and provenance rows use for paths
   are store_paths.PATH_KEYS (source_file, from, source, path, file, dir, folder, store, ...). Exempt, by key:
   PROSE (notes, evidence, why, ...: sentences, which may name where something was once found) and HISTORY (records
   of where a raw file was kept on the machine that fetched it, read by no tool); and the two rows of KNOWN.
2. COMMITTED FILES. No file the repository tracks under src/, tests/, tools/, run.sh, data/ (json), *.tscn, *.tres
   or the other code and config suffixes spells /home/<name> or /Users/<name>, in code or in a comment (the user,
   2026-10-21: "We should not use absolute paths anywhere much"; PLAN.md P1). A location comes from map.conf,
   tools/store_paths.py (map, store, pandora, scratch, beside, ...), res:// or the git common dir; a usage example in
   a comment writes `$(tools/store_paths.py map)`. EXEMPT is the explicit list of what may still spell one, each with
   its reason: data strings that are provenance or history text, and this file's own fixtures. It may only shrink
   (MOST_EXEMPT), and every entry must still be needed.

3. RECORDS. A catalogue's source (source_file, from) is a record {"path", "name"[, "md5", "time", "bytes"]}
   (tools/store_paths.py): path relative to the store, name its file name, and the stamp all three or none: absent
   where no machine with the file has run tools/meshy_kit/stamp_sources.py yet, never an empty string.

Each failure prints the file, the key and the value. Also here: how tools/store_paths.py finds and resolves, that
install.py and img.py read and write through it (the record, the old string and the absolute path with their
warnings, the check of a stamped source before it is used), and the stamp tool on a made-up store.
"""
# A lint over folders the test reaches through `git ls-files` in a tree the caller picks.
# guards: data/*.json tools/*
import ast
import contextlib
import tempfile
import fnmatch
import glob
import importlib.util
import io
import json
import os
import re
import subprocess
import sys
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)
from bake import paths as store_paths  # noqa: E402

HOME_PATH = re.compile(r"^/home/|^/Users/|^~/|^[A-Za-z]:\\")
PROSE = {"notes", "note", "evidence", "why", "what", "about", "_comment", "comment", "prompt", "prompt_source",
         "description", "text", "license", "by"}
HISTORY = {
    "kept_at": "where a raw file or a picture's other copy lay on the machine that fetched it; img.py writes new "
               "ones relative (storage/meshy/JOB/image.png)",
    "location": "data/asset-provenance.json: where the unvendored packs were downloaded to",
}
KNOWN = {
    ("data/place_actions.json", "source"): "a citation of a line in the user's powwow log, not a file a tool opens",
    ("data/asset-provenance.json", "manual_2026_09_29"): "a sentence listing what the user fetched by hand",
}
# An absolute home folder of one machine, in code, a comment or a string. Spelled in pieces so that this file's scan of
# itself is a matter for EXEMPT alone.
ABSOLUTE = re.compile("/" + "home/[A-Za-z0-9_.-]|/" + "Users/[A-Za-z0-9_.-]")
SCANNED = (".gd", ".py", ".sh", ".json", ".tscn", ".tres", ".cfg", ".conf", ".toml", ".yml", ".yaml", ".txt")
SKIPPED = ("assets/", "storage/", "docs/", ".godot/", "native/")
# Files that may still spell a machine path, each with why. Data text that records where something once was (provenance,
# history, a generated file's header) stays; code, comments and usage examples never. Only shrinks: lower MOST_EXEMPT
# with it, and delete an entry when its file no longer needs it (test_every_exemption_is_still_used).
EXEMPT = {
    "tests/test_store_paths.py": "this guard's own fixtures: bad values it must see",
    "data/asset-provenance.json": "provenance sentences: where each pack was downloaded, extracted and kept",
    "data/images/library.json": "history: kept_at, where a picture's other copy lay on the machine that made it",
    "data/weapons.json": "provenance: each model's 'from' sentence names the folder it was made in",
    "data/props/tree_trial.json": "provenance: where the trial's pictures were kept",
    "data/overlays/drafts/place-readings/*.json": "a generated draft's header: the run file it was proposed from",
    "data/socials/socials.json": "provenance: the powwow logs the lines were observed in",
    "data/ui/action_rules.json": "provenance: the powwow logs the rules were read from",
    "data/ui/group_calls.json": "provenance: the player's powwow file the calls come from",
    "data/place_actions.json": "provenance: a citation of a line in the user's powwow log",
    "data/mobs/sides_hand.json": "prose: names the folder a note was read in",
    "data/world/readings/proofreading/rule-judgements.json": "provenance: where the judged runs were kept",
    "data/world/readings/proofreading/zone-flags.json": "provenance: where the zone pass's file was kept",
}
MOST_EXEMPT = 13


def machine_paths(value, key=None):
    """(key, value) for every string in a parsed JSON value that is a home folder's absolute path under a key that is
    neither prose nor history; a list's strings go by the list's key."""
    if isinstance(value, dict):
        for k, v in value.items():
            yield from machine_paths(v, k)
    elif isinstance(value, list):
        for v in value:
            yield from machine_paths(v, key)
    elif isinstance(value, str) and HOME_PATH.match(value) and key not in PROSE and key not in HISTORY:
        yield key, value


def data_offences(root=ROOT):
    """Machine paths in the tracked data files: the same file list as the committed-files scan (scan_list()), so a file git
    ignores (the 14 request files, reading_facts.json, the pack JSONs a checkout may or may not hold) never decides the verdict."""
    found = []
    for name in scan_list(root):
        if not (name.startswith("data/") and name.endswith(".json")):
            continue
        try:
            with open(os.path.join(root, name), encoding="utf-8") as source:
                data = json.load(source)
        except ValueError:
            continue  # the quick gate and json_parse tests say so
        found += [(name, key, value) for key, value in machine_paths(data) if (name, key) not in KNOWN]
    return found


def record_faults(value):
    """What is wrong with a catalogue's source (tools/store_paths.py has the shape): [] when it is a record with a
    relative path in the store, its name, and md5, time and bytes all there and well formed or all absent."""
    if not isinstance(value, dict):
        return ["a bare string, not a record"]
    faults = []
    path = value.get("path", "")
    if not path or store_paths.is_machine_path(path) or "\\" in path or ".." in path.split("/"):
        faults.append("path is not relative to the store, with forward slashes")
    if value.get("name") != path.rsplit("/", 1)[-1]:
        faults.append("name is not the path's file name")
    stamp = [k for k in ("md5", "time", "bytes") if k in value]
    if stamp and len(stamp) != 3:
        faults.append("md5, time and bytes go together")
    if "md5" in value and not re.fullmatch(r"[0-9a-f]{32}", str(value["md5"])):
        faults.append("md5 is not 32 hex digits (absent when unknown, never empty)")
    if "time" in value and not re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ", str(value["time"])):
        faults.append("time is not ISO 8601 UTC, 2026-10-06T19:41:07Z")
    if "bytes" in value and not (isinstance(value["bytes"], int) and value["bytes"] > 0):
        faults.append("bytes is not a size")
    return faults


def tracked(root=ROOT):
    """The repository's tracked files (relative, forward slashes)."""
    out = subprocess.run(["git", "-C", root, "ls-files", "-z"], capture_output=True, text=True, check=True).stdout
    return [name for name in out.split("\0") if name]


def scanned(name, root=ROOT):
    """Whether the absolute-path rule reads this tracked file: code, data and scenes, not the big asset trees."""
    return name.endswith(SCANNED) and not name.startswith(SKIPPED) and os.path.isfile(os.path.join(root, name))


def scan_list(root=ROOT):
    """The one list both path scans read (BAKE.13): the tracked files the rule covers, nothing a checkout merely holds."""
    return [name for name in tracked(root) if scanned(name, root)]


def exempt_by(name):
    """The EXEMPT pattern that covers a file, or None."""
    for pattern in EXEMPT:
        if fnmatch.fnmatch(name, pattern):
            return pattern
    return None


def absolute_lines(names, root=None):
    """{file: [line numbers]} of the files that spell a home folder."""
    found = {}
    for name in names:
        with open(os.path.join(root or ROOT, name), encoding="utf-8", errors="replace") as source:
            lines = [n for n, line in enumerate(source, 1) if ABSOLUTE.search(line)]
        if lines:
            found[name] = lines
    return found


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class Guard(unittest.TestCase):
    def test_no_data_file_names_a_home_folder(self):
        found = data_offences()
        lines = ["%s: \"%s\": \"%s\"" % row for row in found]
        self.assertFalse(found, "absolute paths of one machine in data (write them relative to the store, "
                                "tools/store_paths.py):\n  " + "\n  ".join(lines))

    def test_the_scan_sees_a_bad_value(self):
        bad = {"items": {"1": {"source_file": "/home/db/mume/storage/meshy/grove-2k/oak/model.glb",
                               "from": ["C:\\Users\\x\\kit.glb", "kit-a/split/a_01.glb"],
                               "notes": "/home/db/mume is where it was"}},
               "kept_at": ["/home/aza/Downloads/a.zip"], "new_key": "/Users/x/kit.glb", "dir": "~/kits"}
        self.assertEqual(sorted(machine_paths(bad)), [
            ("dir", "~/kits"), ("from", "C:\\Users\\x\\kit.glb"), ("new_key", "/Users/x/kit.glb"),
            ("source_file", "/home/db/mume/storage/meshy/grove-2k/oak/model.glb")])

    def test_a_gitignored_data_file_is_not_scanned_but_a_tracked_one_is(self):
        with tempfile.TemporaryDirectory() as root:
            def git(*args):
                subprocess.run(["git", "-C", root, *args], check=True, capture_output=True)
            git("init", "-q")
            os.makedirs(os.path.join(root, "data", "local"))
            with open(os.path.join(root, ".gitignore"), "w") as out:
                out.write("data/local/\n")
            bad = json.dumps({"source": "/home/someone/mume/storage/x.glb"})
            for name in ("data/local/request.json", "data/kept.json", "data/untracked.json"):
                with open(os.path.join(root, name), "w") as out:
                    out.write(bad)
            git("add", "data/kept.json", ".gitignore")
            self.assertEqual([row[0] for row in data_offences(root)], ["data/kept.json"])

    def test_both_scans_read_one_tracked_file_list(self):
        with tempfile.TemporaryDirectory() as root:
            def git(*args):
                subprocess.run(["git", "-C", root, *args], check=True, capture_output=True)
            git("init", "-q")
            os.makedirs(os.path.join(root, "data", "local"))
            with open(os.path.join(root, ".gitignore"), "w") as out:
                out.write("data/local/\n")
            bad = json.dumps({"source": "/home/someone/mume/storage/x.glb"})
            for name in ("data/local/request.json", "data/kept.json", "data/untracked.json"):
                with open(os.path.join(root, name), "w") as out:
                    out.write(bad)
            git("add", "data/kept.json")
            self.assertEqual(scan_list(root), ["data/kept.json"])
            self.assertEqual(sorted(absolute_lines(scan_list(root), root)), ["data/kept.json"])
            self.assertEqual({row[0] for row in data_offences(root)}, {"data/kept.json"})
        listed = scan_list()
        self.assertEqual([n for n in listed if n.startswith("data/") and n.endswith(".json")],
                         [n for n in tracked() if n.startswith("data/") and n.endswith(".json") and scanned(n)])
        self.assertTrue(set(listed) <= set(tracked()), "no file the checkout merely holds")

    def test_the_catalogues_name_their_sources_by_record(self):
        named = 0
        stamp = load("store_paths_probe_stamp0", "tools/meshy_kit/stamp_sources.py")
        for path in sorted(glob.glob(os.path.join(ROOT, "data/props/meshy_kits/*.json"))):
            with open(path, encoding="utf-8") as source:
                cat = json.load(source)
            for where, _, value in store_paths.sources(cat):
                named += 1
                self.assertEqual(record_faults(value), [], "%s: %s %s" % (os.path.relpath(path, ROOT), where, value))
            with open(path, encoding="utf-8") as source:
                text = source.read()
            # Each on a line of its own, where the stamp tool rewrites it.
            self.assertEqual(len(stamp.SOURCE.findall(text)), len(list(store_paths.sources(cat))), path)
        self.assertGreater(named, 70, "the catalogues name their sources")

    def test_what_a_record_may_be(self):
        good = {"path": "kits/a/kit.glb", "name": "kit.glb"}
        stamp = {"md5": "9e107d9d372bb6826bd81d3542a419d6", "time": "2026-10-06T19:41:07Z", "bytes": 10}
        self.assertEqual(record_faults(good), [])
        self.assertEqual(record_faults(dict(good, **stamp)), [])
        self.assertEqual(record_faults(dict(good, md5=stamp["md5"])), ["md5, time and bytes go together"])
        self.assertEqual(record_faults("kits/a/kit.glb"), ["a bare string, not a record"])
        for bad in (dict(good, path="/home/db/mume/storage/meshy/kits/a/kit.glb"), dict(good, path="../kits/a/kit.glb"),
                    dict(good, name="other.glb"), dict(good, **dict(stamp, md5="")), dict(good, **dict(stamp, time="")),
                    dict(good, **dict(stamp, bytes=0)), dict(good, **dict(stamp, time="2026-10-06 19:41")),
                    dict(good, path="kits\\a\\kit.glb")):
            self.assertTrue(record_faults(bad), bad)

    def test_no_committed_file_spells_a_machine(self):
        files = scan_list()
        self.assertGreater(len(files), 1500, "the scan sees the repository's code and data")
        for top in ("src/", "tests/", "tools/", "data/"):
            self.assertTrue([n for n in files if n.startswith(top)], top)
        self.assertIn("run.sh", [n for n in tracked() if n.endswith(".sh")])
        found = absolute_lines([n for n in files if exempt_by(n) is None])
        lines = ["%s: line %s" % (name, ", ".join(map(str, rows[:6]))) for name, rows in sorted(found.items())]
        self.assertFalse(found, "an absolute home path in a committed file; find the folder through map.conf, "
                                "tools/store_paths.py (map, store, pandora, scratch, beside), res:// or the git common dir, "
                                "and write usage examples as $(tools/store_paths.py map):\n  " + "\n  ".join(lines))

    def test_every_exemption_is_still_used(self):
        files = scan_list()
        hits = absolute_lines([n for n in files if exempt_by(n) is not None])
        unused = [pattern for pattern in EXEMPT if not any(fnmatch.fnmatch(n, pattern) for n in hits)]
        self.assertFalse(unused, "no file under these EXEMPT entries spells a machine path any more; delete them:\n  "
                         + "\n  ".join(unused))
        self.assertLessEqual(len(EXEMPT), MOST_EXEMPT, "the exemption list only shrinks")
        for reason in EXEMPT.values():
            self.assertTrue(reason.strip())

    def test_no_allowlist_any_more(self):
        self.assertFalse(os.path.exists(os.path.join(TESTS, "store_paths_allowlist.json")),
                         "the rule is zero, not a count; EXEMPT is the only list")

    def test_the_line_scan(self):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "a.sh"), "w") as out:
                out.write("# usage: --map=$(tools/store_paths.py map)\nA=/" + "home/x/mume\n# ok ~/.config\nB=/" + "Users/y/z\n/" + "homestead\n")
            self.assertEqual(absolute_lines(["a.sh"], folder), {"a.sh": [2, 4]})


class Stores(unittest.TestCase):
    def setUp(self):
        clean = {k: v for k, v in os.environ.items()
                 if k not in ("MESHY_STORE", "IMAGES_STORE", "TRIPO_STORE", "MUME_STORAGE", "MANUAL_DOWNLOADS", "MUME_STORE_REPO")}
        patch = mock.patch.dict(os.environ, clean, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def test_the_default_is_beside_the_main_checkout(self):
        common = subprocess.run(["git", "-C", ROOT, "rev-parse", "--path-format=absolute", "--git-common-dir"],
                                capture_output=True, text=True, check=True).stdout.strip()
        beside = os.path.dirname(os.path.dirname(common))
        self.assertEqual(store_paths.beside_checkout(), beside)
        self.assertEqual(store_paths.store_repo(), store_paths.sibling_checkout("indemma-store", beside))
        self.assertIn(os.path.basename(store_paths.store_repo()), store_paths.name_variants("indemma-store"))
        # The sources are in keep/ beside the checkouts (2026-10-29), not in the store checkout.
        for name in ("meshy", "images", "tripo"):
            self.assertEqual(store_paths.store(name), os.path.join(beside, "keep", name))
        self.assertIn(store_paths.downloads(), (os.path.join(beside, "manual_downloads"),
                                                os.path.join(beside, "manual-downloads")))
        # As map.conf finds the map: the store's current map (S1), else adra.xml beside; map_path() the same.
        env = {k: v for k, v in os.environ.items() if k not in ("MUME_MAP", "MUME_STORE_REPO")}
        conf = subprocess.run(["bash", "-c", "source ./map.conf && echo \"$MUME_MAP\""], cwd=ROOT,
                              capture_output=True, text=True, env=env)
        with mock.patch.dict(os.environ, env, clear=True):
            self.assertEqual(conf.stdout.strip(), store_paths.map_path())
        self.assertIn(os.path.dirname(conf.stdout.strip()), (beside, os.path.join(store_paths.store_repo(), "maps")))

    def test_map_conf_reads_the_stores_current_map(self):
        with tempfile.TemporaryDirectory() as tmp:
            maps = os.path.join(tmp, "maps"); os.makedirs(maps)
            env = {**{k: v for k, v in os.environ.items() if k != "MUME_MAP"}, "MUME_STORE_REPO": tmp}
            def conf():
                return subprocess.run(["bash", "-c", "source ./map.conf && echo \"$MUME_MAP\""], cwd=ROOT,
                                      capture_output=True, text=True, env=env).stdout.strip()
            beside = store_paths.beside_checkout()
            self.assertEqual(conf(), os.path.join(beside, "adra.xml"), "no current.txt: adra.xml beside")
            with open(os.path.join(maps, "current.txt"), "w") as f: f.write("adra-2026-10-21-12345678.xml\n")
            self.assertEqual(conf(), os.path.join(beside, "adra.xml"), "current.txt names a file not there")
            open(os.path.join(maps, "adra-2026-10-21-12345678.xml"), "w").close()
            self.assertEqual(conf(), os.path.join(maps, "adra-2026-10-21-12345678.xml"))
            with mock.patch.dict(os.environ, env, clear=True):
                self.assertEqual(store_paths.map_path(), conf())
                self.assertEqual(store_paths.pandora(), os.path.join(tmp, "maps", store_paths.PANDORA_FILE))
            env["MUME_MAP"] = "/elsewhere/x.xml"
            self.assertEqual(conf(), "/elsewhere/x.xml")

    def test_reports_and_readings_runs_are_in_storage_not_docs(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.environ["MUME_STORAGE"] = tmp
            made = store_paths.reports("some-tool")
            self.assertEqual(made, os.path.join(tmp, "reports", "some-tool"))
            self.assertTrue(os.path.isdir(made))
            self.assertEqual(store_paths.readings_runs(), os.path.join(store_paths.keep(), "readings-runs"), "keep/, not storage/")
            self.assertIn("PLAN.md M1", store_paths.missing_input("/x/classes.json"))
        # The avatar preview's default capture goes to the reports folder, not into docs/.
        with open(os.path.join(ROOT, "tools", "avatar_preview.gd")) as f:
            self.assertNotIn("res://docs/", f.read())

    def test_the_run_folders_are_read_from_keep(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.environ["MUME_STORE_REPO"] = os.path.join(tmp, "store")
            os.environ["MUME_STORAGE"] = os.path.join(tmp, "storage")
            with mock.patch.object(store_paths, "beside_checkout", return_value=os.path.join(tmp, "beside")):
                for name in ("readings-runs", "readings-sides", "height-field"):
                    self.assertEqual(store_paths.folder(name), os.path.join(tmp, "beside", "keep", name))
                self.assertEqual(store_paths.readings_runs(), os.path.join(tmp, "beside", "keep", "readings-runs"))
                os.environ["HEIGHT_FIELD_STORE"] = "/else/hf"
                self.assertEqual(store_paths.folder("height-field"), "/else/hf")
                with self.assertRaises(ValueError):
                    store_paths.folder("meshy")

    def test_the_sources_are_in_keep_whatever_the_store_checkout_or_storage(self):
        with tempfile.TemporaryDirectory() as tmp:
            os.environ["MUME_STORE_REPO"] = os.path.join(tmp, "store")
            os.makedirs(os.path.join(tmp, "store", ".git"))
            self.assertEqual(store_paths.store("meshy"), os.path.join(store_paths.keep(), "meshy"))
            os.environ["MUME_STORAGE"] = "/somewhere/storage"
            self.assertEqual(store_paths.store("meshy"), os.path.join(store_paths.keep(), "meshy"), "MUME_STORAGE is not it")

    def test_the_overrides(self):
        os.environ["MUME_STORAGE"] = "/somewhere/storage"
        self.assertEqual(store_paths.store("tripo"), os.path.join(store_paths.keep(), "tripo"))
        os.environ["MESHY_STORE"] = "/else/meshy"
        self.assertEqual(store_paths.store("meshy"), "/else/meshy")
        self.assertEqual(store_paths.store("images"), os.path.join(store_paths.keep(), "images"))
        os.environ["MANUAL_DOWNLOADS"] = "/drop"
        self.assertEqual(store_paths.downloads(), "/drop")
        with self.assertRaises(ValueError):
            store_paths.store("readings")

    def test_the_tools_take_the_default(self):
        for path, names in (("tools/meshy/meshy.py", {"STORE": "meshy"}), ("tools/meshy/prompt.py", {"MESHY_STORE": "meshy"}),
                            ("tools/images/img.py", {"STORE": "images"}),
                            ("tools/tripo/tripo.py", {"STORE": "tripo", "MESHY_STORE": "meshy"})):
            module = load("store_paths_probe_" + os.path.basename(path)[:-3], path)
            for constant, name in names.items():
                self.assertEqual(getattr(module, constant), store_paths.store(name), "%s %s" % (path, constant))
        os.environ["IMAGES_STORE"] = "/pictures"
        self.assertEqual(load("store_paths_probe_img2", "tools/images/img.py").STORE, "/pictures")

    def test_a_relative_path_is_in_the_store(self):
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.assertEqual(store_paths.resolve("grove-2k/oak/model.glb", "/s/meshy", "x.json: source_file"),
                             "/s/meshy/grove-2k/oak/model.glb")
        self.assertEqual(err.getvalue(), "", "no warning for a relative path")

    def test_an_absolute_path_is_read_with_a_warning(self):
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            got = store_paths.resolve("/home/db/mume/storage/meshy/kits/a/kit.glb", "/s/meshy",
                                      "data/props/meshy_kits/a.json: source_file")
        self.assertEqual(got, "/home/db/mume/storage/meshy/kits/a/kit.glb")
        self.assertIn("warning: data/props/meshy_kits/a.json: source_file: absolute path "
                      "/home/db/mume/storage/meshy/kits/a/kit.glb", err.getvalue())

    def test_writing_is_relative_inside_the_store_only(self):
        self.assertEqual(store_paths.relative("/s/meshy/kits/a/kit.glb", "/s/meshy"), "kits/a/kit.glb")
        self.assertEqual(store_paths.relative("/s/meshy/kits/a/kit.glb", "/s/meshy/"), "kits/a/kit.glb")
        self.assertEqual(store_paths.relative("kits/a/kit.glb", "/s/meshy"), "kits/a/kit.glb")
        self.assertEqual(store_paths.relative("/s/meshy-old/kit.glb", "/s/meshy"), "/s/meshy-old/kit.glb")
        held = "keep"
        self.assertEqual(store_paths.beside(store_paths.store("images")), held + "/images")
        self.assertEqual(store_paths.beside(os.path.join(store_paths.store("meshy"), "kraken", "image.png")),
                         held + "/meshy/kraken/image.png")

    def test_a_source_record(self):
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            record = {"path": "kits/a/kit.glb", "name": "kit.glb"}
            self.assertEqual(store_paths.source(record, "/s/meshy", "a.json: source_file"), ("/s/meshy/kits/a/kit.glb", record))
            self.assertEqual(err.getvalue(), "")
            self.assertEqual(store_paths.source("kits/a/kit.glb", "/s/meshy", "a.json: source_file"),
                             ("/s/meshy/kits/a/kit.glb", None))
        self.assertIn("warning: a.json: source_file: a bare path string", err.getvalue())

    def made_up_store(self):
        import tempfile
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        store = os.path.join(folder.name, "storage", "meshy")
        os.makedirs(os.path.join(store, "kits", "a"))
        os.makedirs(os.path.join(store, "single-b"))
        with open(os.path.join(store, "kits", "a", "kit.glb"), "wb") as out:
            out.write(b"glTF kit")
        with open(os.path.join(store, "single-b", "model.glb"), "wb") as out:
            out.write(b"glTF single model")
        os.utime(os.path.join(store, "kits", "a", "kit.glb"), (1759779667, 1759779667))
        os.environ["MESHY_STORE"] = store
        return folder.name, store

    CATALOGUE = ('{\n\t"kit": "a",\n\t"source_file": "%s/kits/a/kit.glb",\n\t"notes":   ["kept  as it is"],\n\t"items": {\n'
                 '\t\t"1": {"name": "A", "piece": "a", "what": "from the kit",\n\t\t\t"from": "kits/a/split/a_01.glb"},\n'
                 '\t\t"2": {"name": "B", "piece": "b",\n'
                 '\t\t\t"source_file": {"path": "single-b/model.glb", "name": "model.glb"}, "tris": 2000}\n\t}\n}\n')

    def test_stamping_fills_what_the_store_has(self):
        folder, store = self.made_up_store()
        stamp = load("store_paths_probe_stamp", "tools/meshy_kit/stamp_sources.py")
        text = self.CATALOGUE % store
        out, seen = stamp.stamp_text(text, store)
        self.assertEqual(seen, [("source_file", "kits/a/kit.glb", "new"), ("from", "kits/a/split/a_01.glb", "missing"),
                                ("source_file", "single-b/model.glb", "new")])
        cat = json.loads(out)
        self.assertEqual(cat["source_file"], {"path": "kits/a/kit.glb", "name": "kit.glb",
                                              "md5": cat["source_file"]["md5"], "time": "2025-10-06T19:41:07Z", "bytes": 8})
        import hashlib
        self.assertEqual(cat["source_file"]["md5"], hashlib.md5(b"glTF kit").hexdigest())
        self.assertEqual(cat["items"]["1"]["from"], {"path": "kits/a/split/a_01.glb", "name": "a_01.glb"},
                         "not in the store: path and name, the stamp absent")
        self.assertEqual(cat["items"]["2"]["source_file"]["bytes"], 17)
        for row in (cat["source_file"], cat["items"]["1"]["from"], cat["items"]["2"]["source_file"]):
            self.assertEqual(record_faults(row), [])
        # Nothing else in the file moves: with the records cut out, the two texts are the same.
        cut = lambda s: stamp.SOURCE.sub("", s)  # noqa: E731
        self.assertEqual(cut(out), cut(text))
        self.assertIn('\t"notes":   ["kept  as it is"],\n', out)
        self.assertIn('"what": "from the kit",', out, "a `from` inside a sentence is not a source")
        # Again: nothing to do. On a machine without the file: the stamp stays.
        again, seen = stamp.stamp_text(out, store)
        self.assertEqual(again, out)
        self.assertEqual([s for _, _, s in seen], ["same", "missing", "same"])
        elsewhere, seen = stamp.stamp_text(out, os.path.join(folder, "empty"))
        self.assertEqual(elsewhere, out)
        self.assertEqual([s for _, _, s in seen], ["missing"] * 3)
        # A copy with another modification time is the same file: the recorded time stands.
        os.utime(os.path.join(store, "kits", "a", "kit.glb"), (1700000000, 1700000000))
        self.assertEqual(stamp.stamp_text(out, store)[0], out)
        # Another file under the name: said, and recorded.
        with open(os.path.join(store, "single-b", "model.glb"), "wb") as o:
            o.write(b"glTF another")
        changed, seen = stamp.stamp_text(out, store)
        self.assertEqual([s for _, _, s in seen], ["same", "missing", "changed"])
        self.assertEqual(json.loads(changed)["items"]["2"]["source_file"]["bytes"], 12)

    def test_the_stamp_tool_rewrites_the_catalogue(self):
        folder, store = self.made_up_store()
        path = os.path.join(folder, "a.json")
        with open(path, "w", encoding="utf-8") as out:
            out.write(self.CATALOGUE % store)
        tool = os.path.join(ROOT, "tools/meshy_kit/stamp_sources.py")
        dry = subprocess.run([sys.executable, tool, path, "--dry"], capture_output=True, text=True, check=True)
        self.assertIn("would be rewritten", dry.stdout)
        with open(path, encoding="utf-8") as source:
            self.assertEqual(source.read(), self.CATALOGUE % store, "--dry writes nothing")
        run = subprocess.run([sys.executable, tool, path], capture_output=True, text=True, check=True)
        self.assertIn("missing  ", run.stdout)
        self.assertIn("from kits/a/split/a_01.glb", run.stdout)
        self.assertIn("3 sources in the store %s: 2 stamped, 0 changed, 0 as recorded, 1 not here; 1 catalogues rewritten"
                      % store, run.stdout)
        with open(path, encoding="utf-8") as source:
            self.assertEqual(json.load(source)["items"]["2"]["source_file"]["bytes"], 17)
        run = subprocess.run([sys.executable, tool, path], capture_output=True, text=True, check=True)
        self.assertIn("0 stamped, 0 changed, 2 as recorded, 1 not here; 0 catalogues rewritten", run.stdout)

    def test_install_checks_a_source_before_using_it(self):
        folder, store = self.made_up_store()
        install = load("store_paths_probe_install", "tools/meshy_kit/install.py")
        record, _ = store_paths.stamped("kits/a/kit.glb", store)
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.assertEqual(install.source_path(record, "cat.json", "source_file"), os.path.join(store, "kits/a/kit.glb"))
            self.assertEqual(install.source_path({"path": "kits/a/kit.glb", "name": "kit.glb"}, "cat.json", "source_file"),
                             os.path.join(store, "kits/a/kit.glb"), "not stamped yet: used as it is")
            self.assertEqual(err.getvalue(), "")
            # The old forms: read, with a warning that names the catalogue and the key.
            self.assertEqual(install.source_path("kits/a/kit.glb", "cat.json", "source_file"), os.path.join(store, "kits/a/kit.glb"))
            self.assertIn("warning: cat.json: source_file: a bare path string", err.getvalue())
            absolute = os.path.join(store, "single-b", "model.glb")
            self.assertEqual(install.source_path(absolute, "cat.json", "items.2.source_file"), absolute)
            self.assertIn("warning: cat.json: items.2.source_file: absolute path " + absolute, err.getvalue())
        with self.assertRaises(SystemExit) as stop:
            install.source_path({"path": "kits/gone/kit.glb", "name": "kit.glb"}, "cat.json", "source_file")
        self.assertIn("cat.json: source_file: missing from this machine's keep/: " + os.path.join(store, "kits/gone/kit.glb"),
                      str(stop.exception))
        with open(os.path.join(store, "kits", "a", "kit.glb"), "wb") as out:
            out.write(b"glTF KIT")   # the same size, other bytes
        with self.assertRaises(SystemExit) as stop:
            install.source_path(record, "cat.json", "source_file")
        self.assertIn("not the source the catalogue names", str(stop.exception))
        self.assertIn("has md5", str(stop.exception))
        with open(os.path.join(store, "kits", "a", "kit.glb"), "wb") as out:
            out.write(b"glTF")
        with self.assertRaises(SystemExit) as stop:
            install.source_path(record, "cat.json", "source_file")
        self.assertIn("is 4 bytes, the catalogue names a file of 8", str(stop.exception))
        cat = {"source_file": record, "items": {"1": {"made": {"from": {"path": "kits/a/split/a_01.glb", "name": "a_01.glb"}}}, "2": {}}}
        self.assertEqual(install.sources_here(cat), (2, ["kits/a/split/a_01.glb"]))

    def test_install_writes_provenance_by_no_machine(self):
        os.environ["MESHY_STORE"] = "/s/meshy"
        install = load("store_paths_probe_install2", "tools/meshy_kit/install.py")
        row = {"id": "meshy-a", "source": "/s/meshy/kit-a", "notes": ["/s/meshy/kit-a is where it is"],
               "files": [{"path": "assets/props/a.glb", "source_file": "/s/meshy/kit-a/download.glb"}]}
        self.assertEqual(install.portable(row), {
            "id": "meshy-a", "source": "kit-a", "notes": ["/s/meshy/kit-a is where it is"],
            "files": [{"path": "assets/props/a.glb", "source_file": "kit-a/download.glb"}]})

    def test_the_library_names_its_store_by_no_machine(self):
        with open(os.path.join(ROOT, "data/images/library.json"), encoding="utf-8") as source:
            self.assertEqual(json.load(source)["store"], "storage/images")

class OldNamesTest(unittest.TestCase):
    """The checkouts beside, the settings and the user's files under the project's old name (FEAT.441): the Indemma
    name first, the old one where only that one is there."""

    def test_sibling_checkout_falls_back_to_the_old_folder(self):
        with tempfile.TemporaryDirectory() as beside:
            old = os.path.join(beside, store_paths.name_variants("indemma-store")[1])
            new = os.path.join(beside, "indemma-store")
            self.assertEqual(store_paths.sibling_checkout("indemma-store", beside), new)  # neither: the new name
            os.mkdir(old)
            self.assertEqual(store_paths.sibling_checkout("indemma-store", beside), old)
            self.assertEqual(store_paths.sibling_checkout(os.path.basename(old), beside), old)
            os.mkdir(new)
            self.assertEqual(store_paths.sibling_checkout("indemma-store", beside), new)  # both: the new one

    def test_env_reads_the_old_variable(self):
        old = store_paths.name_variants("INDEMMA_PROBE_X")[1]
        with mock.patch.dict(os.environ, {old: "7"}, clear=False):
            os.environ.pop("INDEMMA_PROBE_X", None)
            self.assertEqual(store_paths.env("PROBE_X"), "7")
            with mock.patch.dict(os.environ, {"INDEMMA_PROBE_X": "8"}):
                self.assertEqual(store_paths.env("PROBE_X"), "8")
        self.assertEqual(store_paths.env("PROBE_X", "d"), "d")


if __name__ == "__main__":
    unittest.main()
