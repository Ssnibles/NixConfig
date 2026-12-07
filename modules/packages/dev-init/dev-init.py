#!/usr/bin/env python3
"""Scaffold a project from a NixConfig flake template."""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path


def share_dir() -> Path:
    return Path(__file__).resolve().parent.parent / "share/dev-init"


def load_shells() -> dict[str, dict]:
    """Read the shell list that the flake installs next to this script."""
    path = share_dir() / "shells.json"
    if not path.is_file():
        raise RuntimeError(f"shell list not found at {path}")
    shells = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(shells, dict) or not shells:
        raise RuntimeError(f"{path} does not describe any shells")
    return shells


def resolve_config(value: str | None) -> Path:
    candidate = (
        value or os.environ.get("DEV_INIT_CONFIG") or str(Path.home() / "NixConfig")
    )
    root = Path(candidate).expanduser().resolve()
    if not (root / "flake.nix").is_file():
        raise RuntimeError(f"{root} does not look like the NixConfig checkout")
    return root


def run(command: list[str], *, cwd: Path | None = None, dry_run: bool = False) -> None:
    print("+", " ".join(command), file=sys.stderr)
    if dry_run:
        return
    result = subprocess.run(command, cwd=cwd, check=False)
    if result.returncode != 0:
        raise SystemExit(result.returncode)


def lock_project(target: Path, *, dry_run: bool) -> None:
    if os.environ.get("DEV_INIT_SKIP_LOCK") or shutil.which("nix") is None:
        return
    run(["nix", "flake", "lock"], cwd=target, dry_run=dry_run)


def parse_args(shells: dict[str, dict]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Scaffold a project from a NixConfig development shell template.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="The project gets flake.nix, shell.nix, .envrc and flake.lock. "
        "Templates for languages with a standard scaffolder are flake-only, so "
        "create the source files first with cargo new, uv init, and similar. "
        "Enter the shell with `direnv allow`, or run `nix flake update` to move "
        "the nixpkgs pin.",
    )
    parser.add_argument(
        "path", nargs="?", help="Project directory (use . for the current directory)"
    )
    parser.add_argument(
        "-l",
        "--language",
        choices=sorted(shells),
        metavar="SHELL",
        help="Development shell template: " + ", ".join(sorted(shells)),
    )
    parser.add_argument(
        "-c",
        "--config",
        metavar="PATH",
        help="NixConfig checkout that provides the templates (default: $DEV_INIT_CONFIG, then ~/NixConfig)",
    )
    parser.add_argument(
        "--list",
        action="store_true",
        help="List the available shell templates",
    )
    parser.add_argument(
        "--git",
        action="store_true",
        help="Run git init in the new project",
    )
    parser.add_argument(
        "--no-lock",
        action="store_true",
        help="Do not run nix flake lock after copying the template",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print the commands without running them",
    )
    args = parser.parse_args()

    if args.list:
        print("Available shell templates:")
        width = max(len(name) for name in shells)
        for name in sorted(shells):
            shell = shells[name]
            print(f"  {name:<{width}}  {shell.get('description') or ''}".rstrip())
            if shell.get("run"):
                print(f"  {'':<{width}}  first command: {shell['run']}")
        return args

    if not args.path or not args.language:
        parser.print_help()
        print("\nError: a path and --language are required.", file=sys.stderr)
        raise SystemExit(2)

    return args


def main() -> int:
    try:
        shells = load_shells()
    except RuntimeError as err:
        print(f"Error: {err}", file=sys.stderr)
        return 2

    args = parse_args(shells)
    if args.list:
        return 0

    target = Path(args.path).expanduser().resolve()

    if target.exists() and not target.is_dir():
        print(f"Error: {target} is not a directory.", file=sys.stderr)
        return 2

    try:
        config_root = resolve_config(args.config)
    except RuntimeError as err:
        print(f"Error: {err}", file=sys.stderr)
        return 2

    shell = shells[args.language]
    template = f"{config_root}#{args.language}"
    if target.exists():
        copy_command = ["nix", "flake", "init", "-t", template]
        copy_cwd = target
    else:
        target.parent.mkdir(parents=True, exist_ok=True)
        copy_command = ["nix", "flake", "new", str(target), "-t", template]
        copy_cwd = None

    if args.dry_run:
        print(f"Dry run: {args.language} project in {target}")
        print(f"  {' '.join(copy_command)}")
        if not args.no_lock:
            print(f"  nix flake lock (in {target})")
        if args.git:
            print(f"  git init (in {target})")
        return 0

    run(copy_command, cwd=copy_cwd)
    if not args.no_lock:
        lock_project(target, dry_run=False)

    if args.git:
        if shutil.which("git") is None:
            print("Error: git was not found.", file=sys.stderr)
            return 2
        run(["git", "init", "--quiet"], cwd=target)

    print(f"Created {args.language} project in {target}")
    print()
    print("Next:")
    if target != Path.cwd():
        print(f"  cd {target}")
    print("  direnv allow")
    if shell.get("run"):
        print(f"  {shell['run']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
