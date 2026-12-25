"""tools/package_status.py (FEAT.391): a package's attempts, failures and next command, read from fixture package folders in a
temp dir. Reading changes nothing (names, bytes and mtimes are the same after); a running or interrupted run is never landed."""
# guards: tools/package_status.py
import contextlib
import fcntl
import io
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import package_status  # noqa: E402

FAIL = "== 10:00 merged fix/a\n== 10:01 land.sh --gate --bake (merged: fix/a)\nland.sh: tests failed\n== 10:02 FAILED: land.sh exit 1 (land.log)\n"
RESUME = "== 10:10 RESUME at land/p abc1234; the failed run stopped in: land\n== 10:11 land.sh --gate --bake (merged: )\n"


def snapshot(root):
    seen = {}
    for here, dirs, files in os.walk(root):
        for n in dirs + files:
            p = os.path.join(here, n)
            st = os.stat(p)
            seen[p] = (st.st_mtime_ns, open(p, 'rb').read() if os.path.isfile(p) else None)
    return seen


class PackageStatus(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.storage = tmp.name
        self.jobs = os.path.join(tmp.name, 'jobs')
        os.makedirs(self.jobs)

    def package(self, name, files):
        folder = os.path.join(self.storage, 'packages', name)
        os.makedirs(folder, exist_ok=True)
        for f, text in files.items():
            with open(os.path.join(folder, f), 'w') as out:
                out.write(text)

    def status(self, name):
        before = snapshot(self.storage)
        s = package_status.status(name, self.storage, self.jobs)
        self.assertEqual(before, snapshot(self.storage))
        return s

    def test_failed(self):
        self.package('p', {'steps.log': FAIL, 'land.log': 'land.sh: tests failed\n', 'failed-phase': 'land\n'})
        s = self.status('p')
        self.assertEqual(s['state'], 'failed')
        self.assertEqual(s['attempts'][0]['failed_phase'], 'land')
        self.assertEqual(s['attempts'][0]['evidence'], ['land.log'])
        self.assertIn('--resume p', s['next'])

    def test_a_package_without_a_slot_is_no_failed_one_and_its_resume_is_the_next_command(self):
        steps = FAIL.replace("FAILED: land.sh exit 1 (land.log)", "NO SLOT: land.sh exit 75 (land.log): x needs 7.5 GB, 5.8 available")
        self.package('p', {'steps.log': steps, 'land.log': 'land.sh: NO SLOT\n', 'failed-phase': 'land\n'})
        s = self.status('p')
        self.assertEqual(s['state'], 'no-slot')
        self.assertEqual(s['attempts'][0]['state'], 'no-slot')
        self.assertIsNone(s['attempts'][0]['failed'])
        self.assertIn('5.8 available', s['attempts'][0]['no_slot'])
        self.assertIn('--resume p', s['next'])
        self.package('p', {'steps.log': steps + RESUME + "== 10:20 LANDED 1234567\n"})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['no-slot', 'landed'])

    def test_resumed_then_landed_shows_both_and_keeps_logs(self):
        self.package('p', {'steps.log': FAIL + RESUME + "== 10:20 LANDED 1234567\n", 'land.attempt-1.log': 'old\nland.sh: tests failed\n',
                           'land.log': 'new\n'})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['failed', 'landed'])
        self.assertEqual(s['attempts'][0]['evidence'], ['land.attempt-1.log'])
        self.assertEqual(s['attempts'][0]['check'], 'land.sh: tests failed')
        self.assertEqual(s['state'], 'landed')
        self.assertEqual(s['missing_history'], [])

    def test_running_and_interrupted_are_not_landed(self):
        self.package('p', {'steps.log': FAIL + "== 10:10 LANDED 1234567\n" + RESUME})
        me = os.getpid()
        with open('/proc/%d/stat' % me) as f:
            at = f.read().rsplit(') ', 1)[1].split()[19]
        with open(os.path.join(self.jobs, 'package-p.job'), 'w') as f:
            f.write('%d %s 0 - x\n' % (me, at))
        s = self.status('p')
        self.assertEqual(s['state'], 'running')
        self.assertIn('wait_for.sh package-p', s['next'])
        os.remove(os.path.join(self.jobs, 'package-p.job'))
        s = self.status('p')
        self.assertEqual(s['state'], 'interrupted')
        self.assertNotIn('nothing to do', s['next'])

    def test_a_landed_package_with_its_tied_feed_is_one_landed_attempt_with_no_resume(self):
        steps = ("== 10:00 STARTED p (1 branches)\n== 10:01 merged fix/a\n== 10:10 LANDED 1234567\n"
                 "== 10:10 feed: staged: FIX.1\n== 10:10 feed: unchanged: FIX.2\n"
                 "== 10:10 report: FIX.1 changed in this package\n== 10:10 next package: q fix/b\n")
        self.package('p', {'steps.log': steps})
        s = self.status('p')
        self.assertEqual(s['state'], 'landed')
        self.assertEqual(len(s['attempts']), 1)
        self.assertEqual(s['attempts'][0]['state'], 'landed')
        self.assertIsNone(s['feed'])
        self.assertNotIn('--resume', s['next'])

    def test_a_failed_tied_feed_is_reported_separately_with_its_own_recovery(self):
        steps = ("== 10:00 STARTED p (1 branches)\n== 10:10 LANDED 1234567\n"
                 "== 10:10 feed: failed (feed.log); no tied ticket staged\n== 10:10 next package: q fix/b\n")
        self.package('p', {'steps.log': steps, 'feed.json': '{}', 'feed.log': 'land_stages: records refused\n'})
        s = self.status('p')
        self.assertEqual(s['state'], 'landed')
        self.assertEqual(len(s['attempts']), 1)
        self.assertNotIn('--resume', s['next'])
        self.assertIsNotNone(s['feed'])
        self.assertIn('feed: failed', s['feed']['failed'])
        self.assertEqual(s['feed']['log'], os.path.join(self.storage, 'packages', 'p', 'feed.log'))
        self.assertIn('python3 tools/land_stages.py feed --judged=', s['feed']['next'])
        self.assertTrue(s['feed']['next'].endswith(os.path.join('packages', 'p', 'feed.json')))
        shown = io.StringIO()
        with contextlib.redirect_stdout(shown):
            package_status.show(s)
        self.assertIn('feed records failed: feed: failed', shown.getvalue())
        self.assertIn('land_stages.py feed --judged=', shown.getvalue())
        self.assertNotIn('--resume', shown.getvalue())

    def test_actual_reruns_resumes_and_interrupted_attempts_are_separate_attempts(self):
        rerun_after_landing = ("== 10:00 STARTED p (1 branches)\n== 10:10 LANDED 1234567\n"
                               "== 10:10 feed: staged: FIX.1\n"
                               "== 10:20 STARTED p (1 branches)\n== 10:21 merged fix/b\n")
        self.package('p', {'steps.log': rerun_after_landing})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['landed', 'interrupted'])
        self.assertIn('--resume p', s['next'])
        self.package('p', {'steps.log': rerun_after_landing + RESUME})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['landed', 'interrupted', 'interrupted'])
        self.assertEqual(s['attempts'][-1]['resumed_at'], 'abc1234')
        self.assertEqual(s['attempts'][-1]['previous_stopped_in'], 'land')
        self.package('p', {'steps.log': FAIL + "== 10:20 merged fix/b\n== 10:21 LANDED 89abcde\n"})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['failed', 'landed'])
        self.assertEqual(s['state'], 'landed')
        started_twice = ("== 10:00 STARTED p (1 branches)\n== 10:01 merged fix/a\n"
                         "== 10:10 STARTED p (1 branches)\n== 10:11 merged fix/b\n")
        self.package('p', {'steps.log': started_twice})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['interrupted', 'interrupted'])
        self.assertIn('--resume p', s['next'])

    def test_steps_before_started_and_their_started_are_one_attempt(self):
        prefixes = (
            "NOT STARTED (stale landing tools)",
            "the queue: stays queued: p fix/a",
            "batched: the queue's waiting package q joins this one",
            "--allow-stale-tools: ran with stale landing tools (1 tool file(s) behind origin/main at abc1234)",
        )
        for prefix in prefixes:
            with self.subTest(prefix=prefix):
                steps = ("== 10:00 %s\n== 10:01 STARTED p (1 branches)\n"
                         "== 10:02 merged fix/a\n== 10:03 LANDED 1234567\n" % prefix)
                self.package('p', {'steps.log': steps})
                s = self.status('p')
                self.assertEqual(len(s['attempts']), 1)
                self.assertEqual(s['attempts'][0]['state'], 'landed')
                self.assertEqual(s['state'], 'landed')
                self.assertNotIn('--resume', s['next'])

    def test_a_not_started_run_with_nothing_after_it_is_neither_landed_nor_running(self):
        self.package('p', {'steps.log': "== 10:00 NOT STARTED (stale landing tools)\n"})
        s = self.status('p')
        self.assertEqual(len(s['attempts']), 1)
        self.assertNotIn(s['state'], ('landed', 'running'))
        self.package('p', {'steps.log': "== 10:00 STARTED p (1 branches)\n== 10:10 LANDED 1234567\n"
                                       "== 10:20 NOT STARTED (stale landing tools)\n"})
        s = self.status('p')
        self.assertEqual([a['state'] for a in s['attempts']], ['landed', 'interrupted'])
        self.assertNotIn(s['state'], ('landed', 'running'))

    def test_an_older_feed_failure_is_reported_only_while_no_later_feed_worked(self):
        failed = ("== 10:00 STARTED p (1 branches)\n== 10:10 LANDED 1234567\n"
                  "== 10:10 feed: failed (feed.log); no tied ticket staged\n")
        later_landing = "== 11:00 STARTED p (1 branches)\n== 11:10 LANDED 89abcde\n"
        self.package('p', {'steps.log': failed + later_landing})
        s = self.status('p')
        self.assertIsNotNone(s['feed'])
        self.assertIn('feed: failed', s['feed']['failed'])
        self.package('p', {'steps.log': failed + later_landing + "== 11:10 feed: staged: FIX.1\n"})
        s = self.status('p')
        self.assertIsNone(s['feed'])
        self.assertNotIn('land_stages.py feed', s['next'])

    def running(self, name):
        me = os.getpid()
        with open(os.path.join(self.jobs, 'package-%s.job' % name), 'w') as f:
            f.write('%d %s 0 - x\n' % (me, package_status.proc_start(me)))

    def test_a_running_package_says_what_it_waits_for(self):
        """R7 (Fable's exits3 review, 2026-12-04): 'running' for 49 min of landing-queue wait, found by hand."""
        land = FAIL.split('== 10:02')[0]
        queued = "land.sh: waiting in the landing queue behind: RC: x 2026-12-04 00:00 fix/b (land.sh pid 9) (since 1000)\n"
        self.package('p', {'steps.log': land, 'land.log': queued})
        self.running('p')
        slots = os.path.join(self.storage, 'slots')
        os.makedirs(os.path.join(slots, 'queue'))
        me = os.getpid()
        live = open(os.path.join(slots, 'package.live'), 'a')
        self.addCleanup(live.close)
        fcntl.flock(live, fcntl.LOCK_EX)
        with open(os.path.join(slots, 'package'), 'w') as f:
            f.write('%d %s p\n' % (me, package_status.proc_start(me)))
        for joined, holder in ((1300, me), (1100, 999999999)):   # the older ticket's process is gone: not a wait
            with open(os.path.join(slots, 'queue', 'p%016d%08d' % (joined * 10 ** 6, 1)), 'w') as f:
                f.write('%d %s\n' % (holder, package_status.proc_start(me)))
        before = snapshot(self.storage)
        s = package_status.status('p', self.storage, self.jobs, slots=slots, now=1000 + 600)
        self.assertEqual(before, snapshot(self.storage))
        self.assertEqual([w['text'] for w in s['waits']],
                         ['waiting in the landing queue behind RC: x 2026-12-04 00:00 fix/b (land.sh pid 9) for 10 min',
                          'waiting for slots 5 min'])
        # Once land.sh is first in the queue, and for another package's mark, nothing waits.
        self.package('p', {'land.log': queued + 'land.sh: first in the landing queue\n'})
        with open(os.path.join(slots, 'package'), 'w') as f:
            f.write('%d %s other\n' % (me, package_status.proc_start(me)))
        self.assertEqual(package_status.status('p', self.storage, self.jobs, slots=slots, now=1600)['waits'], [])

    def test_a_package_record_without_its_lock_held_is_no_package(self):
        land = FAIL.split('== 10:02')[0]
        self.package('p', {'steps.log': land})
        self.running('p')
        slots = os.path.join(self.storage, 'slots')
        os.makedirs(os.path.join(slots, 'queue'))
        me = os.getpid()
        with open(os.path.join(slots, 'package'), 'w') as f:
            f.write('%d %s p\n' % (me, package_status.proc_start(me)))
        with open(os.path.join(slots, 'queue', 'p%016d%08d' % (1300 * 10 ** 6, 1)), 'w') as f:
            f.write('%d %s\n' % (me, package_status.proc_start(me)))
        self.assertEqual(package_status.status('p', self.storage, self.jobs, slots=slots, now=1600)['waits'], [])

    def test_a_resume_before_its_land_step_shows_no_old_queue_wait(self):
        """Fable's r127 review F1: during a resume's merge and preflight, land.log is still the failed attempt's."""
        queued = "land.sh: waiting in the landing queue behind: RC: x 2026-12-04 00:00 fix/b (land.sh pid 9) (since 1000)\n"
        resumed = FAIL + "== 10:10 RESUME at land/p abc1234; the failed run stopped in: land\n== 10:11 merged fix/c\n"
        self.package('p', {'steps.log': resumed, 'land.log': queued})
        self.running('p')
        slots = os.path.join(self.storage, 'slots')
        self.assertEqual(package_status.status('p', self.storage, self.jobs, slots=slots, now=1600)['waits'], [])
        # The queue's timeout ends a wait too.
        self.package('p', {'steps.log': FAIL.split('== 10:02')[0],
                           'land.log': queued + 'land.sh: the landing queue was not free within 120 min\n'})
        self.assertEqual(package_status.status('p', self.storage, self.jobs, slots=slots, now=1600)['waits'], [])

    def test_legacy_single_log(self):
        self.package('p', {'land.log': 'land.sh: landed abc\n'})
        s = self.status('p')
        self.assertEqual(s['state'], 'unknown')
        self.assertTrue(any('no steps.log' in m for m in s['missing_history']))

    def test_old_replaced_log_is_named_missing(self):
        self.package('p', {'steps.log': FAIL + RESUME + "== 10:20 LANDED 1234567\n", 'land.log': 'new\n'})
        s = self.status('p')
        self.assertEqual(s['attempts'][0]['evidence'], [])
        self.assertEqual(len(s['missing_history']), 1)

    def dead_record(self, host):
        """A job record whose pid is not this test's (a start time no process has) and, if given, its NAME.host."""
        with open(os.path.join(self.jobs, 'package-p.job'), 'w') as f:
            f.write('%d 1 0 - x\n' % os.getpid())
        if host is not None:
            with open(os.path.join(self.jobs, 'package-p.host'), 'w') as f:
                f.write(host + '\n')

    def test_dead_pid_on_this_host_and_namespace_is_interrupted(self):
        self.package('p', {'steps.log': FAIL + RESUME})
        self.dead_record(' '.join(package_status.here()))
        s = self.status('p')
        self.assertTrue(s['job'].startswith('DIED'))
        self.assertEqual(s['state'], 'interrupted')
        self.assertIn('--resume p', s['next'])

    def test_pid_not_visible_from_another_host_namespace_or_old_record_is_unknown_with_no_resume(self):
        name, ns = package_status.here()
        for host in ('other-host ' + ns, name + ' pid:[1]', None):
            with self.subTest(host=host):
                self.package('p', {'steps.log': FAIL + RESUME})
                for f in ('package-p.job', 'package-p.host'):
                    if os.path.exists(os.path.join(self.jobs, f)):
                        os.remove(os.path.join(self.jobs, f))
                self.dead_record(host)
                s = self.status('p')
                self.assertTrue(s['job'].startswith('UNKNOWN'), s['job'])
                self.assertEqual(s['state'], 'unknown')
                self.assertNotIn('--resume', s['next'])
                self.assertEqual(s['attempts'][-1]['state'], 'unknown')

    def test_job_begin_records_host_and_namespace(self):
        import subprocess
        subprocess.run(['bash', '-c', 'source tools/lib/job.sh && job_begin package-q'], cwd=ROOT, check=True,
                       env=dict(os.environ, JOBS_DIR=self.jobs))
        with open(os.path.join(self.jobs, 'package-q.host')) as f:
            self.assertEqual(tuple(f.read().split()), package_status.here())

    def test_a_retried_preflight_keeps_each_attempts_own_log(self):
        """The Codex review (2026-11-28): a failed preflight pointed at preflight.log, which the successful retry had overwritten."""
        first = "== 10:00 merged fix/a\n== 10:01 preflight: tools/preflight.sh (0 applied spec(s) checked)\n== 10:02 FAILED: preflight (preflight.log)\n"
        second = ("== 10:10 RESUME at land/p abc1234; the failed run stopped in: preflight\n"
                  "== 10:11 preflight: tools/preflight.sh (0 applied spec(s) checked)\n== 10:12 land.sh --gate --bake (merged: )\n== 10:20 LANDED 1234567\n")
        self.package('p', {'steps.log': first + second, 'preflight.attempt-1.log': 'preflight: FAIL\n', 'preflight.log': 'preflight: ok\n',
                           'land.log': 'landed\n'})
        s = self.status('p')
        self.assertEqual(s['attempts'][0]['evidence'], ['preflight.attempt-1.log'])
        self.assertEqual(s['missing_history'], [])
        os.remove(os.path.join(self.storage, 'packages', 'p', 'preflight.attempt-1.log'))     # a package from before the copies
        s = self.status('p')
        self.assertEqual(s['attempts'][0]['evidence'], [], 'never the retry\'s log as the failure\'s evidence')
        self.assertTrue(any('preflight.log was replaced' in m for m in s['missing_history']))


if __name__ == '__main__':
    unittest.main()
