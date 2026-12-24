#!/usr/bin/env python3
"""Bound each simulator validation command without stranding its child group.

GitHub's step-level timeout left xcodebuild running on the hosted runner, which
made the next independent simulator test unable to boot. A timeout here remains
a failed check; we only stop this invocation's own process group.
"""
import argparse
import os
import signal
import subprocess
import sys

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--seconds", type=int, required=True)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command
    if command and command[0] == "--":
        command = command[1:]
    if not command or args.seconds < 1:
        parser.error("a positive timeout and command are required")
    print("+", " ".join(command), flush=True)
    child = subprocess.Popen(command, start_new_session=True)

    def stop_group():
        try:
            os.killpg(child.pid, signal.SIGTERM)
        except ProcessLookupError:
            return
        try:
            child.wait(timeout=8)
        except subprocess.TimeoutExpired:
            pass
        try:
            os.killpg(child.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        child.wait()

    def interrupted(signum, _frame):
        stop_group()
        raise SystemExit(128 + signum)

    signal.signal(signal.SIGTERM, interrupted)
    signal.signal(signal.SIGINT, interrupted)
    try:
        status = child.wait(timeout=args.seconds)
    except subprocess.TimeoutExpired:
        print(f"Command exceeded {args.seconds}s. Stopping its own process group.", file=sys.stderr, flush=True)
        stop_group()
        return 124
    if status != 0:
        stop_group()
    return status if status >= 0 else 128 - status

if __name__ == "__main__":
    sys.exit(main())
