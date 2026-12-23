#!/usr/bin/env python3
"""Read-only status of a landing package (FEAT.391): its attempts in order, where each failed, the branch and revisions the logs
name, the evidence files that exist, and the next supported command. A fresh session runs this instead of reading steps.log.

    tools/package_status.py NAME [--json | --waits]

It only reads <storage>/packages/NAME and the job record (<storage>/jobs, as tools/lib/job.sh job_state does): no fetch, no
sync, no recovery, no cursor, no write. It says nothing about freshness: `python3 -m bake.needs` is the one answer for that.
An attempt is LANDED only by a `LANDED` step after its own start; a live job record means RUNNING; an attempt that neither
failed nor landed and has no live job was interrupted (killed, machine restarted). Interrupted needs proof: a pid that does not
answer is dead only on the host and pid namespace that recorded it (jobs/NAME.host); seen from elsewhere the state is UNKNOWN
and no resume command is printed.

WHAT A RUNNING PACKAGE WAITS FOR (R7 of Fable's exits3 review, 2026-12-04: "running" for 49 min of landing-queue wait, found
by hand). Two waits, each from its one owner: its land.sh waiting for the landing queue (the last "waiting in the landing
queue behind: X (since EPOCH)" of land.log with no "first in the landing queue" or "not free within" after it, and only
when the newest attempt wrote land.log), and its own jobs waiting for Godot
slots (the oldest live `queue/p` ticket of tools/godot_slot.sh while the package lock `godot-slots/package.live` is held and `godot-slots/package` names this package; the ticket's
name holds the time it joined the line). Printed as "waiting in the landing queue behind X for N min" and "waiting for slots
N min"; `--waits` prints them as `KIND SINCE MINUTES TEXT` lines for tools/wait_for.sh, which wakes the coordinator when one
passes 5 minutes. GODOT_SLOT_DIR names another slots directory, as for godot_slot.sh.
"""
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402

QUEUE_WAIT = re.compile(r'^land\.sh: waiting in the landing queue (?:\(no worktree made yet\) )?behind: (.*) \(since (\d+)\)\s*$')
QUEUE_ENDS = ('land.sh: first in the landing queue', 'land.sh: the landing queue was not free within')
STEP = re.compile(r'^== (\d\d:\d\d) (.*)$')
LOG_IN_TEXT = re.compile(r'\(([\w.-]+\.log)\)')
LANDED_FOLLOW = ('feed:', 'report:', 'next package:')
NO_SLOT_FOLLOW = ('the queue is held;', 'the queue could NOT be held')
FAILED_FOLLOW = ('next package:',)
PRE_START = ('NOT STARTED', 'the queue:', 'batched:', '--allow-stale-tools:')
# the logs a retry keeps (land_package.sh keep_log) and the step each run of them writes first: an attempt wrote that log
WRITERS = {'land.log': 'land.sh --gate', 'preflight.log': 'preflight: tools/preflight.sh', 'publish.log': 'publish: tools/publish_pending.sh'}
PHASE_LOG = {'merge': 'merge.log', 'sync': 'sync.log', 'specs': 'apply.log', 'found': 'found-run.log',
             'preflight': 'preflight.log', 'publish': 'publish.log'}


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


def proc_start(pid):
    """The kernel's start time of a process (/proc/PID/stat field 22), which tells a live pid from a reused one; '' when gone."""
    stat = read('/proc/%s/stat' % pid)
    return stat.rsplit(') ', 1)[-1].split()[19] if stat and ') ' in stat else ''


def slots_dir():
    """tools/godot_slot.sh's directory: GODOT_SLOT_DIR, else <git common dir>/godot-slots."""
    if os.environ.get('GODOT_SLOT_DIR'):
        return os.environ['GODOT_SLOT_DIR']
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    try:
        common = subprocess.run(['git', '-C', root, 'rev-parse', '--path-format=absolute', '--git-common-dir'],
                                capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return None
    return os.path.join(common, 'godot-slots') if common else None


def queue_wait(land_log):
    """(since, behind) of a land.log whose land.sh waits for the landing queue now, else None."""
    since = None
    for line in (land_log or '').splitlines():
        m = QUEUE_WAIT.match(line)
        if m:
            since = (int(m.group(2)), m.group(1))
        elif line.startswith(QUEUE_ENDS):
            since = None
    return since


def live_package(slots):
    tool = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'godot_slot.sh')
    env = {k: v for k, v in os.environ.items() if k != 'GODOT_SLOT_PACKAGE'}
    env['GODOT_SLOT_DIR'] = slots
    try:
        said = subprocess.run([tool, '--package-status'], env=env, capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.SubprocessError):
        return None
    found = re.match(r'package (\S+) runs', said.stdout) if said.returncode == 0 else None
    return found.group(1) if found else None


def slot_wait(name, slots):
    if not slots:
        return None
    if live_package(slots) != name:
        return None
    oldest = None
    try:
        tickets = os.listdir(os.path.join(slots, 'queue'))
    except OSError:
        return None
    for t in tickets:
        if not re.fullmatch(r'p\d{24}', t):
            continue
        holder = (read(os.path.join(slots, 'queue', t)) or '').split()
        if len(holder) >= 2 and proc_start(holder[0]) == holder[1]:
            joined = int(t[1:17]) / 1e6
            oldest = joined if oldest is None else min(oldest, joined)
    return oldest


def waits(name, folder, slots, now, attempts):
    """The running package's waits, longest first: [{'kind', 'since', 'minutes', 'text'}]. land.log is read only when the newest
    attempt wrote it: before a resume's land.sh step the file is still the previous attempt's (Fable's r127 review, F1)."""
    out = []
    queued = None
    if attempts and 'land.log' in attempts[-1]['wrote']:
        queued = queue_wait(read(os.path.join(folder, 'land.log')))
    if queued:
        minutes = int((now - queued[0]) // 60)
        out.append({'kind': 'queue', 'since': queued[0], 'minutes': minutes,
                    'text': 'waiting in the landing queue behind %s for %d min' % (queued[1], minutes)})
    joined = slot_wait(name, slots)
    if joined is not None:
        minutes = int((now - joined) // 60)
        out.append({'kind': 'slots', 'since': int(joined), 'minutes': minutes, 'text': 'waiting for slots %d min' % minutes})
    return sorted(out, key=lambda w: w['since'])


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
    if proc_start(pid) == at:
        return 'RUNNING ' + pid
    owner = (read(os.path.join(jobs, name + '.host')) or '').split()
    if len(owner) >= 2 and tuple(owner[:2]) == here():
        return 'DIED ' + pid
    return 'UNKNOWN %s (owner %s not visible here)' % (pid, ' '.join(owner[:2]) or 'host not recorded')


def parse_attempts(steps):
    """Split steps.log at each run's start and, for a log without its start step, after each ended attempt; lines that are no step belong to the attempt before them."""
    attempts = []
    for line in steps.splitlines():
        m = STEP.match(line)
        if not m:
            continue
        when, text = m.groups()
        last = attempts[-1] if attempts else None
        follow = last and ((last['landed'] and text.startswith(LANDED_FOLLOW))
                           or (last['no_slot'] and text.startswith(NO_SLOT_FOLLOW))
                           or (last['failed'] and text.startswith(FAILED_FOLLOW)))
        ended = last and (last['failed'] or last['no_slot'] or last['landed']) and not follow
        starts = text.startswith('STARTED ') or text.startswith('RESUME at ')
        if not attempts or ended or (starts and last['started']):
            attempts.append({'number': len(attempts) + 1, 'from': when, 'to': when, 'resumed_at': None, 'previous_stopped_in': None,
                             'merged': [], 'dropped': [], 'failed': None, 'no_slot': None, 'landed': None, 'feed_failed': None,
                             'feed_worked': False, 'started': False, 'land_step': False, 'wrote': []})
        a = attempts[-1]
        if starts or not text.startswith(PRE_START):
            a['started'] = True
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
        elif text.startswith('FAILED: '):
            a['failed'] = text[len('FAILED: '):]
        elif text.startswith('NO SLOT: '):
            a['no_slot'] = text[len('NO SLOT: '):]
        elif text.startswith('LANDED '):
            a['landed'] = text.split()[1].rstrip(';')
        elif text.startswith('feed: failed'):
            a['feed_failed'] = text
            a['feed_worked'] = False
        elif text.startswith('feed: '):
            a['feed_worked'] = True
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


def status(name, storage=None, jobs=None, slots=None, now=None):
    storage = storage or paths.storage()
    jobs = jobs or os.environ.get('JOBS_DIR') or os.path.join(storage, 'jobs')
    folder = os.path.join(storage, 'packages', name)
    out = {'package': name, 'folder': folder, 'branch': 'land/' + name, 'job': job_state('package-' + name, jobs),
           'attempts': [], 'evidence': [], 'missing_history': [], 'state': 'unknown', 'next': None, 'waits': [], 'feed': None}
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
        a['failed_phase'] = nxt['previous_stopped_in'] if nxt else (stopped if a['failed'] or a['no_slot'] else None)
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
        a['state'] = 'landed' if a['landed'] else 'failed' if a['failed'] else 'no-slot' if a['no_slot'] else 'open'
    if attempts:
        last = attempts[-1]
        if out['job'].startswith('RUNNING'):
            out['state'] = 'running'
        elif last['landed']:
            out['state'] = 'landed'
        elif last['failed']:
            out['state'] = 'failed'
        elif last['no_slot']:
            out['state'] = 'no-slot'
        elif out['job'].startswith('UNKNOWN'):
            out['state'] = 'unknown'
        else:
            out['state'] = 'interrupted'
        for a in attempts[:-1]:
            if a['state'] == 'open':
                a['state'] = 'interrupted'
        if last['state'] == 'open':
            last['state'] = out['state']
    elif out['job'].startswith('RUNNING'):
        out['state'] = 'running'
    out['attempts'] = attempts
    feed_failed = None
    for a in reversed(attempts):
        if a['feed_worked']:
            break
        if a['feed_failed']:
            feed_failed = a['feed_failed']
            break
    if feed_failed:
        feed_log = os.path.join(folder, 'feed.log')
        out['feed'] = {'failed': feed_failed, 'log': feed_log if os.path.exists(feed_log) else None,
                       'next': 'python3 tools/land_stages.py feed --judged=%s' % os.path.join(folder, 'feed.json')}
    if out['state'] == 'running':
        out['waits'] = waits(name, folder, slots if slots is not None else slots_dir(), time.time() if now is None else now, attempts)
    held = ''
    if out['state'] == 'no-slot':
        import landing_queue
        held = landing_queue.hold_text(Path(storage) / 'landing-queue.txt', name)
    out['next'] = {'running': 'running: tools/wait_for.sh package-%s' % name,
                   'landed': 'landed: nothing to do',
                   'failed': 'tools/land_package.sh --resume %s [BRANCH...]  (BRANCH: the fix branches; --dry-run first shows the steps)' % name,
                   'no-slot': 'the queue is %s' % held if held else 'tools/land_package.sh --resume %s  (no slot or no memory came: neither pass nor failure, every branch is kept)' % name,
                   'interrupted': 'tools/land_package.sh --resume %s [BRANCH...]  (the run died without a FAILED line; no failed-phase, so it redoes from the landing step)' % name,
                   }.get(out['state'], 'unknown: no resume from here. The run may still be live where it started: ask on its host '
                         '(tools/status.py board, tools/wait_for.sh package-%s), or read %s by hand' % (name, folder))
    if out['state'] == 'landed' and out['feed']:
        out['next'] = 'landed: nothing to do for the package; recover the tied ticket feed alone: %s' % out['feed']['next']
    return out


def show(s):
    print('package %s: %s (job record: %s)' % (s['package'], s['state'].upper(), s['job']))
    for w in s['waits']:
        print('  NOW %s' % w['text'])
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
        if a['no_slot']:
            print('    no slot: %s' % a['no_slot'])
        if a['landed']:
            print('    landed %s' % a['landed'])
        if a['evidence']:
            print('    evidence: %s' % ', '.join(os.path.join(s['folder'], e) for e in a['evidence']))
    for m in s['missing_history']:
        print('  missing history: %s' % m)
    if s['feed']:
        print('  feed records failed: %s' % s['feed']['failed'])
        print('  feed records next: %s' % s['feed']['next'])
    print('  files: %s' % (', '.join(s['evidence']) or 'none'))
    print('  next: %s' % s['next'])


def main(argv):
    args = [a for a in argv if a not in ('--json', '--waits')]
    if len(args) != 1 or args[0].startswith('-'):
        print(__doc__.strip().split('\n\n')[0])
        return 2
    s = status(args[0])
    if '--waits' in argv:
        for w in s['waits']:
            print('%s %d %d %s' % (w['kind'], w['since'], w['minutes'], w['text']))
    elif '--json' in argv:
        print(json.dumps(s, indent=2, sort_keys=True))
    else:
        show(s)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
