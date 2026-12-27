import multiprocessing
import os
import signal
import sys
import unittest
from contextlib import suppress

NO_SANDBOX_PREFIX = "NO SANDBOX: "
NO_SANDBOX_EXIT = 76


def skip_without_sandbox(extra=None, reason=None):
    if reason is None:
        from bake import step_folders
        why = step_folders.sandbox_reason() if extra is None else step_folders.sandbox_reason(tuple(extra))
    else:
        why = reason
    return unittest.skipIf(bool(why), NO_SANDBOX_PREFIX + why)


class ModuleResult(unittest.TextTestResult):
    completed = False

    def addSuccess(self, test):
        self.completed = True
        super().addSuccess(test)

    def addSubTest(self, test, subtest, err):
        if err is None:
            self.completed = True
        super().addSubTest(test, subtest, err)


def run_tests(module, proof=None):
    sys.dont_write_bytecode = True
    sys.pycache_prefix = os.devnull
    if proof:
        sys.path.insert(0, os.path.abspath("tests"))
        argv = ["unittest", module]
    else:
        argv = ["unittest", "discover", "-s", "tests", "-p", module]
    runner = unittest.TextTestRunner(resultclass=ModuleResult)
    result = unittest.main(module=None, argv=argv, testRunner=runner, exit=False).result
    if not result.wasSuccessful():
        return 1
    if any(reason.startswith("NO SLOT: ") for _, reason in result.skipped):
        return 75
    if any(reason.startswith(NO_SANDBOX_PREFIX) for _, reason in result.skipped):
        return NO_SANDBOX_EXIT
    if result.skipped and not (result.completed or result.expectedFailures):
        return 77
    if not result.testsRun:
        return 5
    if proof and not result.skipped:
        open(proof, "x").close()
    return 0


def run_module(module, limit):
    os.setsid()
    signal.signal(signal.SIGALRM, signal.SIG_DFL)
    signal.setitimer(signal.ITIMER_REAL, limit)
    sys.exit(run_tests(module))


def main(module, limit):
    process = multiprocessing.get_context("fork").Process(target=run_module, args=(module, int(limit)))
    process.start()
    process.join()
    code = process.exitcode
    if code == -signal.SIGALRM:
        with suppress(ProcessLookupError):
            os.killpg(process.pid, signal.SIGKILL)
        return 124
    return 128 - code if code < 0 else code


if __name__ == "__main__":
    if sys.argv[1] == "--plain":
        sys.exit(run_tests(*sys.argv[2:]))
    sys.exit(main(*sys.argv[1:]))
