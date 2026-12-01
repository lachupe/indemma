#!/usr/bin/env python3
"""Read-only status of a landing package (FEAT.391): its attempts in order, where each failed, the branch and revisions the logs
name, the evidence files that exist, and the next supported command. A fresh session runs this instead of reading steps.log.

    tools/package_status.py NAME [--json]

It only reads <storage>/packages/NAME and the job record (<storage>/jobs, as tools/lib/job.sh job_state does): no fetch, no
sync, no recovery, no cursor, no write. It says nothing about freshness: `python3 bake/stale.py` is the one planner for that.
An attempt is LANDED only by a `LANDED` step after its own start; a live job record means RUNNING; an attempt that neither
failed nor landed and has no live job was interrupted (killed, machine restarted). Interrupted needs proof: a pid that does not
answer is dead only on the host and pid namespace that recorded it (jobs/NAME.host); seen from elsewhere the state is UNKNOWN
and no resume command is printed.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths  # noqa: E402

STEP = re.compile(r'^== (\d\d:\d\d) (.*)$')
LOG_IN_TEXT = re.compile(r'\(([\w.-]+\.log)\)')
# the logs a retry keeps (land_package.sh keep_log) and the step each run of them writes first: an attempt wrote that log
WRITERS = {'land.log': 'land.sh --gate', 'preflight.log': 'preflight: tools/preflight.sh', 'publish.log': 'publish: tools/publish_pending.sh'}
PHASE_LOG = {'merge': 'merge.log', 'sync': 'sync.log', 'specs': 'apply.log', 'found': 'found-run.log',
             'preflight': 'preflight.log', 'props': 'props-bake.log', 'publish': 'publish.log'}


def read(path):
    try:
        with open(path, encoding='utf-8', errors='replace') as f:
            return f.read()
    except OSError:
        return None


def here():
    """This process's host and pid namespace: a pid is only meaningful inside the namespace that gave it."""
    try:
        ns = os.readlink('/proc/self/ns/pid')
    except OSError:
        ns = '-'
    return os.uname().nodename, ns


def job_state(name, jobs):
    """tools/lib/job.sh job_state's answer (DONE code / RUNNING pid / DIED pid / NONE), and one more: UNKNOWN pid.

    A pid that does not answer here is DIED only when the record's NAME.host (written by job_begin: host and pid namespace)
    is this host and this namespace. Read from another host, a container or a sandbox with its own pid namespace, a live
    run's pid is simply not visible: that is UNKNOWN, never DIED (2026-11-28: a Codex sandbox read the running s1128h as
    interrupted and was offered a resume)."""
    status = read(os.path.join(jobs, name + '.status'))
    if status is not None:
        parts = status.split()
        return 'DONE %s' % (parts[1] if len(parts) > 1 else '1')
    record = read(os.path.join(jobs, name + '.job'))
    if record is None or len(record.split()) < 2:
        return 'NONE'
    pid, at = record.split()[:2]
    stat = read('/proc/%s/stat' % pid)
    now = stat.rsplit(') ', 1)[-1].split()[19] if stat and ') ' in stat else ''
    if now == at:
        return 'RUNNING ' + pid
    owner = (read(os.path.join(jobs, name + '.host')) or '').split()
    if len(owner) >= 2 and tuple(owner[:2]) == here():
        return 'DIED ' + pid
    return 'UNKNOWN %s (owner %s not visible here)' % (pid, ' '.join(owner[:2]) or 'host not recorded')


def parse_attempts(steps):
    """Split steps.log at each `RESUME at` step and after each run's end; lines that are no step (the tails of logs) belong to the attempt before them."""
    attempts = []
    for line in steps.splitlines():
        m = STEP.match(line)
        if not m:
            continue
        when, text = m.groups()
        # FAILED and LANDED end a run: a later step that is no RESUME is a plain re-run of the same name (it starts from main).
        ended = attempts and (attempts[-1]['failed'] or attempts[-1]['landed']) and not text.startswith('next package')
        if not attempts or ended or text.startswith('RESUME at '):
            attempts.append({'number': len(attempts) + 1, 'from': when, 'to': when, 'resumed_at': None, 'previous_stopped_in': None,
                             'merged': [], 'dropped': [], 'failed': None, 'landed': None, 'land_step': False, 'wrote': []})
        a = attempts[-1]
        a['to'] = when
        a['wrote'].extend(log for log, marker in WRITERS.items() if text.startswith(marker) and log not in a['wrote'])
        m = re.match(r'RESUME at (\S+) (\S+); the failed run stopped in: (\S+)', text)
        if m:
            a['resumed_at'], a['previous_stopped_in'] = m.group(2).rstrip(';'), m.group(3)
        elif text.startswith('merged '):
            a['merged'].append(text.split()[1])
        elif text.startswith('DROPPED '):
            a['dropped'].append(text.split()[1].rstrip(':'))
        elif text.startswith('land.sh --gate'):
            a['land_step'] = True
        elif text.startswith('FAILED: '):   # a landed attempt may quote a gate's FAILED lines, which are no step
            a['failed'] = text[len('FAILED: '):]
        elif text.startswith('LANDED '):
            a['landed'] = text.split()[1].rstrip(';')
    return attempts


def kept_logs(folder, log):
    """The copies of one log that survive, oldest first: NAME.attempt-N.log (land_package.sh keep_log), then NAME.log."""
    stem = log[:-len('.log')]
    kept = sorted((f for f in os.listdir(folder) if re.fullmatch(re.escape(stem) + r'\.attempt-\d+\.log', f)),
                  key=lambda f: int(re.findall(r'(\d+)\.log$', f)[0]))
    return kept + ([log] if os.path.exists(os.path.join(folder, log)) else [])


def land_logs(folder):
    return kept_logs(folder, 'land.log')


def failed_check(log_text):
    """The line of a land log that says why land.sh stopped, when it says."""
    for line in reversed((log_text or '').splitlines()):
        if re.search(r'FAILED|failed|refused|nothing pushed', line):
            return line.strip()[:200]
    return None


def status(name, storage=None, jobs=None):
    storage = storage or paths.storage()
    jobs = jobs or os.environ.get('JOBS_DIR') or os.path.join(storage, 'jobs')
    folder = os.path.join(storage, 'packages', name)
    out = {'package': name, 'folder': folder, 'branch': 'land/' + name, 'job': job_state('package-' + name, jobs),
           'attempts': [], 'evidence': [], 'missing_history': [], 'state': 'unknown', 'next': None}
    if not os.path.isdir(folder):
        out['missing_history'].append('no folder %s' % folder)
        out['next'] = 'none: no such package here (start it with tools/land_package.sh %s BRANCH...)' % name
        return out
    out['evidence'] = sorted(f for f in os.listdir(folder) if os.path.isfile(os.path.join(folder, f)))
    steps = read(os.path.join(folder, 'steps.log'))
    attempts = parse_attempts(steps) if steps else []
    if not attempts:
        out['missing_history'].append('no steps.log: attempts, failed phase and revisions are unknown')
    stopped = (read(os.path.join(folder, 'failed-phase')) or '').strip() or None
    # A kept log belongs to the attempt that wrote it (its WRITERS step); the newest copy to the newest such attempt.
    for log in WRITERS:
        writers = [a for a in attempts if log in a['wrote']]
        for a, copy in zip(reversed(writers), reversed(kept_logs(folder, log))):
            a.setdefault('logs', {})[log] = copy
        for a in writers:
            if log not in a.get('logs', {}):
                out['missing_history'].append('attempt %d: its %s was replaced by a later attempt before earlier logs were kept' % (a['number'], log))
    for a in attempts:
        a.setdefault('logs', {})
        if a['logs'].get('land.log'):
            a['land_log'] = a['logs']['land.log']
    for i, a in enumerate(attempts):
        nxt = attempts[i + 1] if i + 1 < len(attempts) else None
        a['failed_phase'] = nxt['previous_stopped_in'] if nxt else (stopped if a['failed'] else None)
        evidence = []
        if a['failed']:
            m = LOG_IN_TEXT.search(a['failed'])
            cited = m.group(1) if m else PHASE_LOG.get(a['failed_phase'])
            if cited in WRITERS:
                evidence.append(a['logs'].get(cited))            # this attempt's own copy, or none: never a later attempt's
            elif cited and a is attempts[-1]:
                evidence.append(cited)                           # a log no retry keeps: only the last attempt's is surely its own
            elif cited:
                out['missing_history'].append('attempt %d: its %s may have been overwritten by a later attempt' % (a['number'], cited))
        a['evidence'] = [e for e in evidence if e and e in out['evidence']]
        a['check'] = (failed_check(read(os.path.join(folder, a['land_log']))) if a.get('land_log') and a['failed'] else None) or a['failed']
        a['state'] = 'landed' if a['landed'] else 'failed' if a['failed'] else 'open'
    if attempts:
        last = attempts[-1]
        if out['job'].startswith('RUNNING'):
            out['state'] = 'running'
        elif last['landed']:
            out['state'] = 'landed'
        elif last['failed']:
            out['state'] = 'failed'
        elif out['job'].startswith('UNKNOWN'):
            out['state'] = 'unknown'
        else:
            out['state'] = 'interrupted'
        if last['state'] == 'open':
            last['state'] = out['state']
    elif out['job'].startswith('RUNNING'):
        out['state'] = 'running'
    out['attempts'] = attempts
    out['next'] = {'running': 'running: tools/wait_for.sh package-%s' % name,
                   'landed': 'landed: nothing to do',
                   'failed': 'tools/land_package.sh --resume %s [BRANCH...]  (BRANCH: the fix branches; --dry-run first shows the steps)' % name,
                   'interrupted': 'tools/land_package.sh --resume %s [BRANCH...]  (the run died without a FAILED line; no failed-phase, so it redoes from the landing step)' % name,
                   }.get(out['state'], 'unknown: no resume from here. The run may still be live where it started: ask on its host '
                         '(tools/coordinator_status.sh, tools/wait_for.sh package-%s), or read %s by hand' % (name, folder))
    return out


def show(s):
    print('package %s: %s (job record: %s)' % (s['package'], s['state'].upper(), s['job']))
    print('  branch %s; folder %s' % (s['branch'], s['folder']))
    for a in s['attempts']:
        head = 'attempt %d (%s-%s): %s' % (a['number'], a['from'], a['to'], a['state'])
        if a['failed_phase']:
            head += ' in phase %s' % a['failed_phase']
        print('  ' + head)
        if a['resumed_at']:
            print('    resumed at %s' % a['resumed_at'])
        if a['merged'] or a['dropped']:
            print('    merged: %s%s' % (' '.join(a['merged']) or '-', '; dropped: ' + ' '.join(a['dropped']) if a['dropped'] else ''))
        if a['failed']:
            print('    failed check: %s' % a['check'])
        if a['landed']:
            print('    landed %s' % a['landed'])
        if a['evidence']:
            print('    evidence: %s' % ', '.join(os.path.join(s['folder'], e) for e in a['evidence']))
    for m in s['missing_history']:
        print('  missing history: %s' % m)
    print('  files: %s' % (', '.join(s['evidence']) or 'none'))
    print('  next: %s' % s['next'])


def main(argv):
    args = [a for a in argv if a != '--json']
    if len(args) != 1 or args[0].startswith('-'):
        print(__doc__.strip().split('\n\n')[0])
        return 2
    s = status(args[0])
    if '--json' in argv:
        print(json.dumps(s, indent=2, sort_keys=True))
    else:
        show(s)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
