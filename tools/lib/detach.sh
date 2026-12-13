# shellcheck shell=bash
# detach CMD [ARG...]: start CMD in its own session, in the background, holding none of the caller's open files (FIX.427).
# A detached job outlives its starter; an inherited descriptor outlives it too, and with it any flock on it: land.sh's
# landing-queue lock (fd 9) rode into sync_checkout.sh's background import, which then waited on the package slot while the
# next package waited on the queue lock (a 40 min deadlock, 2026-11-09). Every descriptor above 2 is closed in the child before
# CMD runs; stdin is /dev/null, stdout and stderr go where the caller points them (default /dev/null). CMD starts with every signal
# at its default (env --default-signal): a script's background start ignores SIGINT, and a job must still stop on it. The one way
# tools/ starts a detached job (tests/test_detach.py forbids setsid/nohup elsewhere).
detach() {
  ( setsid bash -c '
      for fd in /proc/$$/fd/*; do n="${fd##*/}"; (( n > 2 )) && eval "exec $n>&-"; done 2>/dev/null
      exec env --default-signal "$@"' detach "$@" < /dev/null & )
}
