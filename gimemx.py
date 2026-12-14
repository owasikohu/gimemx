#!/usr/bin/env python3
"""Inspect macOS launch agents and test their startup under Darling."""

import argparse
from pathlib import Path, PurePosixPath
import plistlib
import subprocess
import sys


def inspect(root):
    found = False
    for path in sorted(root.rglob("*.plist")):
        if path.parent.name not in {"LaunchAgents", "LaunchDaemons"}:
            continue
        found = True
        with path.open("rb") as stream:
            job = plistlib.load(stream)
        argv = job.get("ProgramArguments") or []
        executable = job.get("Program") or (argv[0] if argv else None)
        print(f"{path.relative_to(root)}")
        print(f"  Label: {job.get('Label', '(none)')}")
        print(f"  Program: {executable}")
        print(f"  ProgramArguments: {argv!r}")
        print(f"  MachServices: {job.get('MachServices', {})!r}")
    if not found:
        raise ValueError("no LaunchAgents or LaunchDaemons plists found")


def guest(*argv, timeout):
    subprocess.run(["darling", "shell", *argv], check=True, timeout=timeout)


def check(timeout):
    result = subprocess.run(
        ["darling", "shell", "/usr/bin/uname", "-s"],
        check=True, timeout=timeout, text=True, stdout=subprocess.PIPE,
    )
    if result.stdout.strip() != "Darwin":
        raise ValueError(f"expected Darwin, got {result.stdout.strip()!r}")
    print("Darwin")


def start(plist, label, timeout):
    # Darling's shell accepts a command line. Restrict guest parameters to
    # characters that do not require shell escaping.
    import re

    if not PurePosixPath(plist).is_absolute() or not re.fullmatch(
        r"/[A-Za-z0-9_./-]+\.plist", plist
    ):
        raise ValueError("use an absolute guest plist path without spaces")
    if not re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_.-]*", label):
        raise ValueError("invalid launchd label")
    guest("/bin/launchctl", "load", plist, timeout=timeout)
    guest("/bin/launchctl", "start", label, timeout=timeout)
    guest("/bin/launchctl", "list", label, timeout=timeout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--timeout", type=int, default=30, help="seconds per command")
    commands = parser.add_subparsers(dest="command", required=True)
    inventory = commands.add_parser("inspect", help="inspect an extracted package")
    inventory.add_argument("root", type=Path)
    commands.add_parser("check", help="check the Darling guest runtime")
    launch = commands.add_parser("start", help="load and start a guest launch job")
    launch.add_argument("plist")
    launch.add_argument("label")
    args = parser.parse_args()
    if args.timeout < 1:
        parser.error("--timeout must be positive")
    try:
        if args.command == "inspect":
            inspect(args.root)
        elif args.command == "check":
            check(args.timeout)
        else:
            start(args.plist, args.label, args.timeout)
    except FileNotFoundError as exc:
        print(f"gimemx: missing file or command: {exc.filename}", file=sys.stderr)
        return 1
    except (ValueError, OSError, subprocess.SubprocessError) as exc:
        print(f"gimemx: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
