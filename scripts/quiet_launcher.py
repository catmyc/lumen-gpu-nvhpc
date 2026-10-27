#!/usr/bin/env python3
"""Used as CMake RULE_LAUNCH_* when -DYAMBO_VERBOSE_BUILD=OFF.

Runs the command, appends its output to the log file (first argument),
and prints it on screen only if the command fails.
"""
import fcntl
import subprocess
import sys


def main(argv):
    log, cmd = argv[0], argv[1:]
    res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    out = res.stdout.decode(errors="replace")

    with open(log, "a") as f:
        fcntl.flock(f, fcntl.LOCK_EX)  # keep entries intact with parallel builds
        f.write("+ " + " ".join(cmd) + "\n" + out)
        fcntl.flock(f, fcntl.LOCK_UN)

    if res.returncode != 0:
        sys.stderr.write(out)
    return res.returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
