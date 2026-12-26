"""Shared parallel unittest.TestSuite for scratch-isolated tool test modules."""
import concurrent.futures
import os
import unittest


class _CapturingResult(unittest.TestResult):
    def __init__(self):
        super().__init__()
        self.events = []

    def startTest(self, test):
        super().startTest(test)
        self.events.append(("startTest", (test,)))

    def stopTest(self, test):
        super().stopTest(test)
        self.events.append(("stopTest", (test,)))

    def addError(self, test, err):
        super().addError(test, err)
        self.events.append(("addError", (test, err)))

    def addFailure(self, test, err):
        super().addFailure(test, err)
        self.events.append(("addFailure", (test, err)))

    def addSuccess(self, test):
        super().addSuccess(test)
        self.events.append(("addSuccess", (test,)))

    def addSkip(self, test, reason):
        super().addSkip(test, reason)
        self.events.append(("addSkip", (test, reason)))

    def addExpectedFailure(self, test, err):
        super().addExpectedFailure(test, err)
        self.events.append(("addExpectedFailure", (test, err)))

    def addUnexpectedSuccess(self, test):
        super().addUnexpectedSuccess(test)
        self.events.append(("addUnexpectedSuccess", (test,)))

    def addSubTest(self, test, subtest, err):
        super().addSubTest(test, subtest, err)
        self.events.append(("addSubTest", (test, subtest, err)))


def _flatten_tests(suite):
    items = []
    for item in suite:
        if isinstance(item, unittest.TestSuite):
            items.extend(_flatten_tests(item))
        else:
            items.append(item)
    return items


class ParallelSuite(unittest.TestSuite):
    def __init__(self, tests=(), *, heavy=(), sequential_classes=(), sequential_methods=(), prepare=None, max_workers=None):
        super().__init__(tests)
        self._heavy = set(heavy)
        self._sequential_classes = tuple(sequential_classes)
        self._sequential_methods = set(sequential_methods)
        self._prepare = prepare
        self._max_workers = max_workers

    def run(self, result, debug=False):
        tests = _flatten_tests(self)
        if debug or len(tests) <= 1:
            return super().run(result, debug=debug)
        if self._prepare is not None:
            self._prepare()
        classes = list(dict.fromkeys(type(t) for t in tests))
        entered = []
        try:
            for cls in classes:
                cls.setUpClass()
                entered.append(cls)
            sequential = [
                t for t in tests
                if isinstance(t, self._sequential_classes) or getattr(t, "_testMethodName", "") in self._sequential_methods
            ]
            sequential_ids = {id(t) for t in sequential}
            parallel = [t for t in tests if id(t) not in sequential_ids]
            for test in sequential:
                if result.shouldStop:
                    return result
                test(result)
            if parallel:
                ordered = sorted(parallel, key=lambda t: 0 if getattr(t, "_testMethodName", "") in self._heavy else 1)
                workers = self._max_workers or min(6, os.cpu_count() or 4)
                with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
                    futures = [pool.submit(self._run_case, t) for t in ordered]
                    for fut in futures:
                        captured = fut.result()
                        if result.shouldStop:
                            break
                        for name, args in captured.events:
                            getattr(result, name)(*args)
        finally:
            for cls in reversed(entered):
                try:
                    cls.tearDownClass()
                finally:
                    cls.doClassCleanups()
        return result

    @staticmethod
    def _run_case(test):
        captured = _CapturingResult()
        test(captured)
        return captured
