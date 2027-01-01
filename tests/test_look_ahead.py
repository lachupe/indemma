"""The look-ahead after a red bake (BAKE.173): the later steps in a throwaway copy, nothing of it comes back, the next bake stops it; and the
places that judge a whole result stop a real bake exactly where and how they did.

    python3 -m unittest tests.test_look_ahead"""
import contextlib
import fcntl
import hashlib
import io
import os
import shutil
import subprocess
import sys
import time
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import look_ahead, recipe, step_folders  # noqa: E402
from bake.shared import fault, manifest, paths  # noqa: E402
from bake.shared import store as piece_store  # noqa: E402
from tests import python_test_timeout  # noqa: E402
from tests.test_step_folders import StepProject  # noqa: E402

CHILD = [sys.executable, "-c", "import sys; sys.path.insert(0, %r); from tests import test_look_ahead; test_look_ahead.child(*sys.argv[1:])" % ROOT]
KIND = "made_up"


def made_up():
    """Three kinds of faults in one line of steps: b and c tell theirs, d crashes, e reads d, g is Godot's, f writes where it may not, z judges."""
    return {
        "a": recipe.Code(writes=("one.txt",)),
        "b": recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",)),
        "c": recipe.Code(reads=(("b", "two.txt"),), writes=("three.txt", ("store", KIND))),
        "d": recipe.Code(reads=(("a", "one.txt"),), writes=("four.txt",)),
        "e": recipe.Code(reads=(("d", "four.txt"),), writes=("five.txt",)),
        "f": recipe.Code(reads=(("a", "one.txt"),), writes=("six.txt",)),
        "z": recipe.Code(entry=step_folders.VERIFY, reads=(("a", "one.txt"), ("d", "four.txt"), ("store", KIND)), writes=("verified.json",)),
    }


def python(text):
    return "PYTHONPATH=%s %s -c %s" % (ROOT, sys.executable, "'%s'" % text)


def tells(words):
    return python('import sys; from bake.shared import fault; sys.exit(0 if fault.tell("%s") else 1)' % words)


def puts():
    return python('from bake.shared import paths, store; held = store.Store(paths.bake_store()); tx = held.tx(); '
                  'inner = tx.__enter__(); inner.put("%s", "x", {"n": 2}, "c"); tx.__exit__(None, None, None); held.close()' % KIND)


def scripts(work, tmp, slow=False):
    out = {tag: os.path.join(work, tag, "out") for tag in made_up()}
    closed = " ".join("! touch %s/new 2>/dev/null &&" % os.path.join(tmp, name) for name in ("store", "run/work", "checkout/data"))
    return {
        "a": "echo one > %s/one.txt" % out["a"],
        "b": "%s && echo two > %s/two.txt" % (tells("b is crooked"), out["b"]),
        "c": ("sleep 120; " if slow else "") + "%s && %s && echo three > %s/three.txt" % (tells("c leans on b"), puts(), out["c"]),
        "d": "echo the roof fell in; exit 3",
        "e": "echo five > %s/five.txt" % out["e"],
        "f": "%s echo kept > %s/cache/new && echo six > %s/six.txt" % (closed, tmp, out["f"]),
        "z": 'echo "FAIL: a door is shut"; echo "asked $0 $*"; exit 1',
    }


def commands(work, tmp, slow=False, mended=False):
    own = scripts(work, tmp, slow)
    if mended:
        own.update({"b": "echo two > %s/b/out/two.txt" % work, "c": "%s && echo three > %s/c/out/three.txt" % (puts(), work),
                    "d": "echo four > %s/d/out/four.txt" % work, "z": "echo {} > %s/z/out/verified.json" % work})
    return {tag: ["bash", "-c", script, "verify"] for tag, script in own.items()}


def begins(work, _map):
    os.makedirs(os.path.join(work, ".store"), exist_ok=True)
    paths.write_json(os.path.join(work, ".store", "begin.json"), {"seq": 0, "store": "made-up"})


def begins_as_a_release(work, map_path):
    from bake.inputs import ingest
    with mock.patch.object(ingest, "ingest"), mock.patch("bake.bake_store_driver.recipe_writer", return_value=True):
        step_folders._begin(work, map_path)


def begins_never(_work, _map):
    raise ValueError("room 7 has no sector")


def on_map(own, map_path):
    return {tag: [*argv, "--map=" + map_path, map_path] for tag, argv in own.items()}


BEGINS = {"release": begins_as_a_release, "never": begins_never}


@contextlib.contextmanager
def recipe_of(tmp):
    project = os.path.join(tmp, "checkout")
    with mock.patch.object(recipe, "RELEASE_STEPS", made_up()), mock.patch.object(recipe, "LAND_STEP", "a"), \
            mock.patch.object(look_ahead, "TOLD", ("b", "c")), mock.patch.object(manifest, "PROJECT", project), \
            mock.patch.object(step_folders, "WORLD", os.path.join(project, "data", "world")), \
            mock.patch.object(step_folders, "ASSETS", os.path.join(project, "assets")), \
            mock.patch.object(step_folders, "static_sums", side_effect=lambda tag: {tag + ".sh": "1"}):
        yield


def child(what, tmp, slow, run):
    """The detached process and the one in the sandbox, with the made-up recipe."""
    def tell(folder):
        with open(os.path.join(tmp, "coordinator"), "w") as handle:
            handle.write(folder)
    plain = recipe.Code(reads=(("a", "one.txt"), ("d", "four.txt"), ("store", KIND)), writes=("verified.json",))
    with recipe_of(tmp), mock.patch.dict(recipe.RELEASE_STEPS, {"z": plain} if slow == "mended" else {}):
        if what == "trial":
            with mock.patch.object(look_ahead, "FREE_GB", 0), mock.patch.object(look_ahead, "MEMORY_MB", 0):
                sys.exit(look_ahead.trial("map", False, [*CHILD, "look", tmp, slow], lambda: ""))
        if what == "look":
            own = commands(look_ahead.work_of(run), tmp, slow == "slow", slow == "mended")
            own = on_map(own, "map") if slow == "release" else own
            sys.exit(look_ahead.look(run, [*CHILD, "inside", tmp, slow, run], own, tell))
        asked = {"map-bound": ["bash", "-c", "echo the map moved; exit 1"], "found-fresh": ["true"]} if slow == "release" else {}
        sys.exit(look_ahead.inside(run, BEGINS.get(slow, begins), asked))


def sums(*folders):
    """{path: its bytes' sum, mode and time} of everything under `folders`."""
    found = {}
    for folder in folders:
        for base, _dirs, files in os.walk(folder):
            for name in files:
                path = os.path.join(base, name)
                if os.path.islink(path):
                    found[path] = os.readlink(path)
                    continue
                with open(path, "rb") as handle:
                    found[path] = (hashlib.sha256(handle.read()).hexdigest(), os.stat(path).st_mode, os.stat(path).st_mtime_ns)
    return found


class Red(StepProject):
    """A made-up bake that stopped at its red step b, as release.sh leaves it."""

    def setUp(self):
        super().setUp()
        os.environ.update({"MUME_STORAGE": os.path.join(self.tmp, "storage"), "GODOT_SLOT_DIR": os.path.join(self.tmp, "slots")})
        os.makedirs(os.path.join(self.tmp, "cache"))
        held = piece_store.Store(paths.bake_store())
        with held.tx() as tx:
            tx.put(KIND, "x", {"n": 1}, "c")
        held.close()
        self.enterContext(recipe_of(self.tmp))
        own = commands(self.work, self.tmp)
        self.assertEqual(step_folders.run("a", self.work, own["a"]), 0)
        self.assertNotEqual(step_folders.run("b", self.work, own["b"]), 0, "a real bake stops on a told fault")
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", "out", "two.txt")))
        self.enterContext(mock.patch.object(look_ahead, "FREE_GB", 0))
        self.enterContext(mock.patch.object(look_ahead, "MEMORY_MB", 0))
        self.addCleanup(look_ahead.stop)

    def real(self):
        return sums(os.path.join(self.tmp, "store"), self.work, os.path.join(self.tmp, "cache"), self.project)

    def start(self, tag="b", slow="", **named):
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            self.assertEqual(look_ahead.start(self.work, tag, "map", argv=[*CHILD, "look", self.tmp, slow], **named), 0)
        return said.getvalue()

    def run_folder(self):
        return look_ahead.runs()[0]

    def found(self):
        try:
            with open(os.path.join(self.run_folder(), look_ahead.LIST)) as handle:
                return handle.read()
        except (FileNotFoundError, IndexError):
            return ""

    def until(self, what, seconds=60):
        end = time.monotonic() + seconds
        while not what():
            if time.monotonic() > end:
                own = os.path.join(self.run_folder(), look_ahead.OWN)
                with open(own) as handle:
                    self.fail("waited %d s; the list:\n%s\nits own words:\n%s" % (seconds, self.found(), handle.read()))
            time.sleep(0.05)

    def free(self):
        with open(look_ahead.lock_file(), "a+") as lock:
            return look_ahead._take(lock)


@python_test_timeout.skip_without_sandbox()
class InItsSandbox(Red, unittest.TestCase):
    def test_every_fault_is_told_and_nothing_real_changes(self):
        before = self.real()
        self.assertIn("looked at in a throwaway copy", self.start())
        self.until(self.free)
        found = self.found()
        for words in ("[b] RED", "    b is crooked", "[c] RED", "    c leans on b", "[d] CRASHED: exit 3", "    the roof fell in",
                      "[e] left out: it reads what d never made", "[f] held", "[z] RED", "    FAIL: a door is shut",
                      "ended: RED b c z; CRASHED d; left out e; held f"):
            self.assertIn(words, found)
        rows = {line[1]: line for line in found.splitlines() if line.startswith("[")}
        self.assertEqual({tag for tag, line in rows.items() if "may follow from the first" in line}, {"c", "z"})
        with open(os.path.join(self.run_folder(), look_ahead.LOGS, "stepz.log")) as handle:
            self.assertIn("--absent four.txt", handle.read())
        self.assertEqual(self.real(), before)
        self.assertEqual(sorted(os.listdir(self.run_folder())), sorted((look_ahead.LIST, look_ahead.LOGS, look_ahead.PLAN, look_ahead.OWN)))
        with open(os.path.join(self.tmp, "coordinator")) as handle:
            self.assertEqual(handle.read(), self.run_folder())
        self.assertNotEqual(step_folders.why_not(self.work, "b", commands(self.work, self.tmp)["b"]), "", "the resume starts at the red step")

    def test_the_next_bake_stops_it_and_the_bake_lock_is_held_for_the_copy_alone(self):
        before = self.real()
        lock = os.environ["BAKE_LOCK"]
        with open(lock, "a") as held:
            fcntl.flock(held.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            self.start(slow="slow")
        self.until(lambda: "[b] RED" in self.found())
        with open(lock, "a") as probe:
            fcntl.flock(probe.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        run = self.run_folder()
        self.until(lambda: look_ahead.members(run))
        self.assertFalse(self.free())
        self.assertIn("not started: another one runs", self.start())
        began = time.monotonic()
        with contextlib.redirect_stdout(io.StringIO()) as said:
            self.assertEqual(look_ahead.stop(), 0)
        self.assertLess(time.monotonic() - began, look_ahead.STOP_S)
        self.assertIn("stopped (pid", said.getvalue())
        self.assertTrue(self.free())
        self.assertEqual(look_ahead.members(run), [])
        self.assertFalse(os.path.exists(look_ahead.copy_of(run)))
        self.assertIn("b is crooked", self.found())
        self.assertIn("stopped: a landing or a bake started", self.found())
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "coordinator")))
        self.assertEqual(self.real(), before)


class BeforeABake(Red):
    """A store no bake has failed on, and a trial asked of it."""

    def trial(self, slow="", go_on=False, busy=""):
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            code = look_ahead.trial("map", go_on, [*CHILD, "look", self.tmp, slow], lambda: busy)
        return code, said.getvalue()

    def copies(self):
        return [run for run in (look_ahead.runs() if os.path.isdir(look_ahead.home()) else []) if os.path.isdir(look_ahead.copy_of(run))]


@python_test_timeout.skip_without_sandbox()
class Trial(BeforeABake, unittest.TestCase):
    def test_it_names_every_red_step_and_changes_nothing_real(self):
        before = self.real()
        code, said = self.trial()
        self.assertEqual(code, 1, said)
        for words in ("before any bake", "[a] held", "[b] RED", "    b is crooked", "[c] RED", "[d] CRASHED: exit 3",
                      "[e] left out: it reads what d never made", "[f] held", "[z] RED"):
            self.assertIn(words, said)
        self.assertEqual(self.real(), before)
        self.assertTrue(self.free())
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "coordinator")), "the one who asked reads the list")
        with open(os.environ["BAKE_LOCK"], "a") as lock:
            fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)

    def last_good(self, map_path):
        """A finished run of a and f on the map at `map_path`, as release.sh leaves it: its hash seed set, kept as the store's last good one."""
        good = os.path.join(self.tmp, "good")
        with mock.patch.dict(os.environ, {"PYTHONHASHSEED": "0"}):
            begins_as_a_release(good, map_path)
            own = on_map(commands(good, self.tmp), map_path)
            for tag in ("a", "f"):
                script = own[tag] if tag == "a" else ["bash", "-c", "echo six > %s/f/out/six.txt" % good, *own[tag][3:]]
                self.assertEqual(step_folders.run(tag, good, script), 0)
        done = os.path.join(good, "f", step_folders.DONE)
        record = paths.read_json(done)
        paths.write_json(done, dict(record, argv=step_folders._normalized(own["f"], good)), sort_keys=True)
        held = piece_store.Store(paths.bake_store())
        with held.tx() as tx:
            tx.db.execute("INSERT OR REPLACE INTO meta VALUES ('last_good', ?)", (good,))
        held.close()
        return good

    def test_steps_the_last_good_run_finished_are_not_run_from_a_plain_shell_and_another_map_folder(self):
        self.last_good("/the/landing/map")
        with mock.patch.dict(os.environ):
            os.environ.pop("PYTHONHASHSEED", None)
            code, said = self.trial("release")
        self.assertEqual(code, 1, said)
        for words in ("[map-bound] RED: release.sh would refuse before step 1", "    the map moved", "[found-fresh] held",
                      "[a] kept: nothing it reads changed", "[f] kept", "[b] RED"):
            self.assertIn(words, said)
        self.assertNotIn("Every step runs", said)

    def test_a_last_good_run_that_is_gone_is_said(self):
        good = self.last_good("/the/landing/map")
        step_folders._writable(good)
        shutil.rmtree(good)
        said = self.trial("release")[1]
        self.assertIn("Every step runs, not only the woken ones: the store's last good run", said)
        self.assertIn("[a] held", said)

    def test_a_begin_that_fails_is_told_by_its_error(self):
        code, said = self.trial("never")
        self.assertEqual(code, 1, said)
        self.assertIn("[begin] CRASHED", said)
        self.assertIn("    ValueError: room 7 has no sector", said)
        self.assertNotIn("itself broke", said)

    def test_after_a_mend_it_goes_on_in_the_copy_and_a_green_one_leaves_none(self):
        self.trial()
        self.assertEqual(len(self.copies()), 1)
        code, said = self.trial("mended", go_on=True)
        self.assertEqual(code, 0, said)
        for words in ("[a] kept: nothing it reads changed", "[f] kept", "[b] held", "[c] held", "[d] held", "[e] held", "[z] held"):
            self.assertIn(words, said)
        self.assertEqual(self.copies(), [])

    def test_a_copy_of_a_store_that_moved_is_not_gone_on_with(self):
        self.trial()
        held = piece_store.Store(paths.bake_store())
        with held.tx() as tx:
            tx.put(KIND, "y", {"n": 5}, "c")
        held.close()
        code, said = self.trial("mended", go_on=True)
        self.assertEqual(code, look_ahead.REFUSED)
        self.assertIn("the store has moved", said)

    def test_a_landing_stops_it_and_takes_its_copy(self):
        before = self.real()
        own = subprocess.Popen([*CHILD, "trial", self.tmp, "slow", ""], stdout=subprocess.PIPE, text=True)
        self.until(lambda: "[b] RED" in self.found())
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(look_ahead.stop(), 0)
        said = own.communicate(timeout=30)[0]
        self.assertNotEqual(own.returncode, 0)
        self.assertIn("stopped: a landing or a bake started", said)
        self.assertEqual(self.copies(), [])
        self.assertEqual(self.real(), before)


class TrialRefused(BeforeABake, unittest.TestCase):
    def refused(self, words, **named):
        code, said = self.trial(**named)
        self.assertEqual(code, look_ahead.REFUSED)
        self.assertIn(words, said)
        self.assertEqual(self.copies(), [])

    def test_beside_a_package_a_bake_or_another(self):
        self.refused("package nb1 runs", busy="package nb1 runs")
        with open(os.environ["BAKE_LOCK"], "a") as held:
            fcntl.flock(held.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            self.refused("a bake runs")
        with open(look_ahead.lock_file(), "a+") as held:
            fcntl.flock(held.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            self.refused("another look-ahead or trial runs")

    def test_with_a_setting_no_bake_has(self):
        with mock.patch.object(manifest, "knobs", return_value={"PYTHONHASHSEED": "0", "PLACE_BY_HAND_LAYER": "off"}):
            self.refused("PLACE_BY_HAND_LAYER set in the environment")

    def test_without_room_a_store_or_a_copy(self):
        self.refused("start without --go-on", go_on=True)
        with mock.patch.object(look_ahead, "FREE_GB", 1 << 30):
            self.refused("of the disk free, less than")
        with mock.patch.dict(os.environ, {paths.STORE_ENV: os.path.join(self.tmp, "none", "pieces.sqlite")}):
            self.refused("no piece store at")


class NotStarted(Red, unittest.TestCase):
    def none(self, said):
        self.assertIn("not started: ", said)
        self.assertEqual(look_ahead.runs() if os.path.isdir(look_ahead.home()) else [], [])

    def test_too_little_disk_or_memory(self):
        with mock.patch.object(look_ahead, "FREE_GB", 1 << 30):
            said = self.start()
        self.none(said)
        self.assertIn("of the disk free, less than", said)
        with mock.patch.object(look_ahead, "MEMORY_MB", 1 << 40):
            said = self.start()
        self.none(said)
        self.assertIn("of memory are free, less than", said)

    def test_a_bake_with_nothing_behind_its_fault(self):
        self.none(self.start(tag=""))
        self.none(self.start(tag="a"))
        self.none(self.start(tag="z"))
        self.none(self.start(tag="b", stopped=True))

    def test_what_a_dead_one_left_is_removed(self):
        left = os.path.join(look_ahead.home(), "old")
        os.makedirs(os.path.join(left, look_ahead.COPY, "work", "a", "out"))
        os.chmod(os.path.join(left, look_ahead.COPY, "work", "a", "out"), 0o555)
        self.assertEqual(look_ahead.stop(), 0)
        self.assertEqual(os.listdir(left), [])


class InTheCopy(Red, unittest.TestCase):
    """What the steps in the copy come to, without the sandbox."""

    def setUp(self):
        super().setUp()
        self.one = os.path.join(look_ahead.home(), "one")
        self.scripts = {"f": "echo six > %s/f/out/six.txt" % look_ahead.work_of(self.one)}

    def inside(self, first="b", **steps):
        run = self.one
        os.makedirs(look_ahead.copy_of(run))
        os.makedirs(os.path.join(run, look_ahead.LOGS))
        plan = {"kept": self.work, "tag": first, "map": "map"}
        look_ahead._copy_all(plan, run)
        plan["commands"] = commands(look_ahead.work_of(run), self.tmp)
        plan["commands"].update({tag: ["bash", "-c", script, "verify"] for tag, script in self.scripts.items()})
        paths.write_json(os.path.join(run, look_ahead.PLAN), plan)
        with mock.patch.dict(os.environ, look_ahead.environment(run)), mock.patch.dict(recipe.RELEASE_STEPS, steps), \
                contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(look_ahead.inside(run), 0)
        return self.found()

    def test_a_crash_of_the_bake_is_not_run_again_and_its_readers_are_left_out(self):
        with mock.patch.object(look_ahead, "TOLD", ()):
            found = self.inside()
        self.assertIn("[b] CRASHED: the bake's own failure, not run again", found)
        self.assertIn("[c] left out: it reads what b never made", found)
        self.assertIn("[f] held", found)

    def test_an_earlier_step_the_red_one_overtook_is_looked_at_too(self):
        """d was red beside b, which never ended: b and c are run for their own faults, and neither is called lost."""
        found = self.inside(first="d")
        self.assertIn("b is crooked", found)
        self.assertIn("c leans on b", found)
        self.assertIn("[d] CRASHED: the bake's own failure, not run again", found)
        self.assertNotIn("[a]", found)

    def test_a_held_step_hands_the_mark_of_the_first_fault_on(self):
        """c reads b's file and holds, z reads c's pieces and is red: z may follow from b."""
        work = look_ahead.work_of(self.one)
        with mock.patch.dict(self.scripts, {"c": "%s && echo three > %s/c/out/three.txt" % (puts(), work),
                                            "z": "%s && echo {} > %s/z/out/verified.json" % (tells("a door is shut"), work)}):
            found = self.inside(z=recipe.Code(reads=(("a", "one.txt"), ("store", KIND)), writes=("verified.json",)))
        self.assertIn("[c] held", found)
        self.assertRegex(found, r"\[z\] RED.*\(may follow from the first\)")

    def test_a_verify_in_the_middle_judges_what_is_there(self):
        """e judges d's file, which the crash never made, and another: it is asked for the rest, and its fault is told."""
        judge = recipe.Code(entry=step_folders.VERIFY, reads=(("a", "one.txt"), ("d", "four.txt")))
        with mock.patch.dict(self.scripts, {"e": 'echo "FAIL: a side is loose"; echo "asked $*"; exit 1'}):
            found = self.inside(e=judge)
        self.assertRegex(found, r"\[e\] RED.*what d never made is not judged")
        self.assertIn("    FAIL: a side is loose", found)
        self.assertIn("[z] RED", found)
        with open(os.path.join(self.run_folder(), look_ahead.LOGS, "stepe.log")) as handle:
            self.assertIn("asked --absent four.txt", handle.read())

    def test_a_verify_that_can_judge_nothing_is_left_out_and_never_held(self):
        judge = recipe.Code(entry=step_folders.VERIFY, reads=(("d", "four.txt"),))
        with mock.patch.dict(self.scripts, {"e": "exit %d" % fault.NONE_JUDGED}):
            found = self.inside(e=judge)
        self.assertIn("[e] left out: each of its checks needs what d never made", found)
        self.assertNotIn("[e] held", found)

    def test_a_step_done_before_is_named_as_not_run(self):
        real = step_folders.why_not
        with mock.patch.object(step_folders, "why_not", side_effect=lambda work, tag, *more, **named: "" if tag == "f" else real(work, tag, *more, **named)):
            found = self.inside()
        self.assertIn("[f] kept: done before the bake stopped, not run", found)
        self.assertNotIn("[f] held", found)

    def test_a_change_of_the_checkout_is_seen(self):
        def git(*words):
            subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@example.invalid", *words], cwd=self.project, check=True, capture_output=True)
        code = os.path.join(self.project, "code.py")
        git("init", "-q")
        seen = [look_ahead._checkout()]
        for text in ("one", "two"):
            with open(code, "w") as handle:
                handle.write(text)
            git("add", "code.py")
            if text == "one":
                git("commit", "-qm", "one", "code.py")
            seen.append(look_ahead._checkout())
            self.assertEqual(look_ahead._checkout(), seen[-1])
        os.utime(code, ns=(1, 1))
        seen.append(look_ahead._checkout())
        self.assertEqual([one in seen[:at] for at, one in enumerate(seen)], [False] * 4)

    def test_the_runner_is_refused_with_the_look_aheads_switch(self):
        with mock.patch.dict(os.environ, {fault.ENV: "/nowhere"}), mock.patch.object(step_folders, "run") as ran, \
                mock.patch.object(step_folders, "try_step") as tried, mock.patch.object(step_folders, "try_all") as every, \
                contextlib.redirect_stderr(io.StringIO()) as said:
            for argv in (["run", "b", "--work", self.work], ["try", "b", "--work", self.work], ["try-all", "--work", self.work],
                         ["recalculate", "--work", self.work, "--step", "b"]):
                self.assertEqual(step_folders.main(argv), 5)
        for one in (ran, tried, every):
            one.assert_not_called()
        self.assertIn(fault.ENV, said.getvalue())

    def test_godots_steps_are_left_out_where_its_sandbox_does_not_work(self):
        godot = made_up()["f"]._replace(files=(step_folders.GODOT_RUN,))
        with mock.patch.object(look_ahead, "nested", return_value=False):
            found = self.inside(f=godot)
        self.assertIn("[f] left out: Godot's sandbox does not work", found)

    def test_a_reader_of_a_crashed_steps_pieces_is_left_out(self):
        crash = {"c": made_up()["c"]._replace(reads=(("d", "four.txt"),))}
        order = {tag: crash.get(tag, code) for tag, code in made_up().items()}
        order = {tag: order[tag] for tag in ("a", "b", "d", "c", "e", "f", "z")}
        order["f"] = order["f"]._replace(reads=(("store", KIND),))
        with mock.patch.object(recipe, "RELEASE_STEPS", order):
            found = self.inside()
            with open(os.path.join(self.run_folder(), look_ahead.LOGS, "stepz.log")) as handle:
                self.assertIn("--unwritten " + KIND, handle.read())
        self.assertIn("[c] left out: it reads what d never made", found)
        self.assertIn("[f] left out: it reads what c never made", found)


class Places(unittest.TestCase):
    """Every place that tells a fault: without the look-ahead's file it stops where it did, in its words; with it, it goes on and writes."""

    def setUp(self):
        import tempfile
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.notes = os.path.join(tmp.name, "told")
        self.out = tmp.name
        self.enterContext(mock.patch.dict(os.environ))
        os.environ.pop(fault.ENV, None)

    def looking(self):
        os.environ[fault.ENV] = self.notes

    def told(self):
        return fault.told(self.notes)

    def test_the_places_are_the_steps_the_look_ahead_runs_again(self):
        telling = set()
        for tag, code in recipe.RELEASE_STEPS.items():
            path = os.path.join(ROOT, *(code.entry or "bake").split(".")) + ".py"
            if os.path.isfile(path):
                with open(path, encoding="utf-8") as handle:
                    if "fault.tell(" in handle.read():
                        telling.add(tag)
        self.assertEqual(telling - {look_ahead.steps()[-1]}, set(look_ahead.TOLD), "the last verify shares its module with the others")

    def test_a_real_bake_is_never_told_to_go_on(self):
        self.assertFalse(fault.tell("crooked"))
        self.looking()
        self.assertTrue(fault.tell(["crooked", "bent\nfence"]))
        self.assertEqual(self.told(), ["crooked", "bent\nfence"])

    def test_every_verify_but_the_last(self):
        from bake.tools import verify
        stages = ["--stage=" + stage for stage in verify.STAGES if stage != verify.RELEASE]
        self.assertGreater(len(stages), 1)
        with mock.patch.object(verify, "verify", return_value=False):
            self.assertEqual([verify.main(["world", stage]) for stage in stages], [1] * len(stages))
            self.looking()
            self.assertEqual([verify.main(["world", stage]) for stage in stages], [0] * len(stages))
            self.assertEqual(verify.main(["world", "--stage=release", "--out=" + self.out]), 1, "a red world is never stamped, not even in a copy")
        self.assertFalse(os.path.exists(os.path.join(self.out, "verified.json")))

    def test_a_verify_after_a_crash_asks_its_own_stage(self):
        from bake.tools import verify
        with mock.patch.object(verify, "asked_present", return_value=False) as asked:
            for stage in verify.STAGES:
                self.assertEqual(verify.main(["world", "--stage=" + stage, "--absent", "gone.json", "--unwritten", "drawn"]), 1)
                self.assertEqual(asked.call_args.args, ("world", ["gone.json"], ["drawn"], False, stage))
            asked.return_value = None
            self.assertEqual(verify.main(["world", "--stage=caves", "--absent", "gone.json"]), fault.NONE_JUDGED)

    def extras(self, **result):
        from bake.side_pieces import side_pieces
        made = (dict({"dikes": [], "failures": {}, "unseated": [], "face_walls": {}}, **result), [], "the report")
        with mock.patch.object(side_pieces, "stage", return_value=made), mock.patch("bake.cave_shell.shell_members.read"), \
                mock.patch("bake.people.people_pieces.stored_ids"), mock.patch.object(side_pieces, "seat_ceiling", return_value=1), \
                mock.patch.object(side_pieces, "room_facts_in", return_value={}), mock.patch.object(side_pieces, "reliefs_in", return_value={}), \
                mock.patch("bake.side_pieces.side_frames.write", return_value=b"written"), mock.patch.object(side_pieces.wall_pieces, "step"), \
                contextlib.redirect_stderr(io.StringIO()):
            return side_pieces.extras("", self.out, "", ways_store="none")

    def test_the_side_pieces(self):
        cases = (({"dikes": ["space:t: whole ground"]}, "side pieces: a town's dike is not dug as stated: space:t: whole ground"),
                 ({"failures": {"T1": [("1:east", "hangs")]}},
                  "side pieces: 1 rule failures (T0/T1/T3/T7/T8/T9/T10/T11/T12), 0 in frames; see the report above"),
                 ({"unseated": ["1:east", "2:east"]},
                  "side pieces: 2 leaf ways whose seat stands no wall, over the ceiling 1 (%s: it only falls)" % os.path.join("tests", "leaf_seat_ratchet.json")))
        for result, words in cases:
            with self.subTest(words), self.assertRaises(SystemExit) as stopped:
                self.extras(**result)
            self.assertEqual(stopped.exception.code, words)
        self.looking()
        self.assertEqual(self.extras(**{key: value for result, _words in cases for key, value in result.items()}), ("the report", b"written"))
        self.assertEqual(self.told(), [words for _result, words in cases])

    def test_the_cave_shells_hollow(self):
        from bake.cave_shell import step
        loose = {"frame": [("e", 1)] * (step.LOOSE_MOST + 1)}
        words = r"^cave_shell: the hollow stands open \(FIX.796 step 3, mesh.loose_edges\(\)\): %d loose edges in 1 frames, the most in frame %d \(first at " % (
            step.LOOSE_MOST + 1, step.LOOSE_MOST + 1)
        step.hollow_closed({})
        with self.assertRaisesRegex(ValueError, words):
            step.hollow_closed(loose)
        self.looking()
        step.hollow_closed(loose)
        self.assertRegex(self.told()[0], words)

    def test_the_ground_owners(self):
        from bake.ground_owners import ground_owners
        with mock.patch("bake.shared.store.Store"), mock.patch.object(ground_owners, "read"), \
                mock.patch.object(ground_owners, "compose", return_value={"counts": {}}), \
                mock.patch.object(ground_owners, "faults", return_value=["two owners at 1,1"]), \
                mock.patch.object(ground_owners, "write", return_value="the file") as write, \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()) as said:
            argv = ["--in=" + self.out, "--out=" + self.out, "--store=none"]
            self.assertEqual(ground_owners.main(argv), 1)
            write.assert_not_called()
            self.assertEqual(said.getvalue(), "ground_owners: FAULT two owners at 1,1\nground_owners: 1 faults; nothing written\n")
            self.looking()
            self.assertEqual(ground_owners.main(argv), 0)
            write.assert_called_once()
        self.assertEqual(self.told(), ["two owners at 1,1"])

    def test_the_ways_that_fit_nowhere(self):
        from bake.ways import land_ways, way_refusals
        ways, ends = mock.Mock(), {"1": {}}
        with mock.patch.object(way_refusals, "refused", return_value=[]) as refused, \
                mock.patch.object(way_refusals, "unfitted", return_value=["1 down", "2 down"]), \
                mock.patch.object(way_refusals, "unfit_ceiling", return_value=1):
            words = "^2 ways down fit on no spot of their plate, not even a trapdoor's opening, more than the 1 of "
            with self.assertRaisesRegex(land_ways.Refused, words):
                land_ways.checked(ways, ends, lambda _line: None)
            self.looking()
            self.assertIs(land_ways.checked(ways, ends, lambda _line: None), ends)
            self.assertRegex(self.told()[0], words)
            self.assertEqual(self.told()[1:], ["1 down", "2 down"])
            refused.return_value = ["1 up: no exit there"]
            with self.assertRaisesRegex(land_ways.Refused, "^1 up: no exit there$"):
                land_ways.checked(ways, ends, lambda _line: None)


class LandingStopsIt(unittest.TestCase):
    def test_every_script_that_needs_the_machine_ends_it_once_its_turn_has_come(self):
        """The bake it waited for may have gone red and started one: a stop before the wait would miss it."""
        call = "bake.look_ahead stop"
        for script, turn, stop, work in (("bake/release.sh", "flock -n 9", call, "ready_or_stop \"$SCRATCH"),
                                         ("tools/land.sh", 'note "first in the landing queue"', "|| look_ahead_stop\n", "export LANDING_QUEUE_HELD=1"),
                                         ("tools/land_package.sh", "\nland_turn_release\n", call, 'job_record "package-')):
            with open(os.path.join(ROOT, script), encoding="utf-8") as handle:
                text = handle.read()
            self.assertEqual(text.count(call), 1, script)
            self.assertLess(text.index(turn), text.index(stop), script)
            self.assertLess(text.index(stop), text.index(work, text.index(turn)), script)


if __name__ == "__main__":
    unittest.main()
