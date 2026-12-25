"""Per-user Windows companion for the offline V2 observer."""
import argparse
import contextlib
from dataclasses import dataclass
from logging.handlers import RotatingFileHandler
import logging
import os
from pathlib import Path
import time
from types import SimpleNamespace

import psutil

import observe
from recovery_ui import RecoveryPanel


@dataclass
class Boundary:
    time: float
    profile: str
    slots: dict
    cursor: dict | None


def arm(root):
    """Sample only directory metadata and the end of the VISE log before launch."""
    profile, slots = observe.inventory(root)
    log = root / "bin" / "vise.log"
    try:
        with log.open("rb") as f:
            f.seek(0, os.SEEK_END)
            cursor = observe.log_position(log, f)
    except FileNotFoundError:
        cursor = None
    return Boundary(time.time(), profile, slots, cursor)


def games(bin_dir):
    matches = []
    for proc in psutil.process_iter(["name"]):
        name = (proc.info["name"] or "").casefold()
        if name not in ("larp.exe", "larp-znver5.exe"):
            continue
        try:
            if Path(proc.exe()) == bin_dir / name and proc.is_running():
                matches.append(proc)
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            continue
    return matches


def session(root, proc, boundary, stop):
    # psutil checks creation time as well as PID, including on PID reuse.
    if boundary and proc.create_time() <= boundary.time:
        boundary = None
    mode = "armed" if boundary else "late start, historical scan"
    print(f"Found game PID {proc.pid} ({mode})", flush=True)
    args = SimpleNamespace(once=False, confirm=None, spend_token=None, launch=boundary)
    panel = RecoveryPanel()
    try:
        observe.observe(root, args, lambda: stop() or not proc.is_running(), panel)
    finally:
        panel.cancel()


def supervise(root, stop, wait=time.sleep):
    bin_dir = root / "bin"
    boundary = None
    previous = None
    while not stop():
        try:
            found = games(bin_dir)
            if not found:
                if boundary is None:
                    boundary = arm(root)
                    print("Armed before launch. Waiting for this LMB installation.", flush=True)
                previous = None
            elif len(found) == 1:
                proc = found[0]
                if proc != previous:
                    previous = proc
                    # Consume the boundary once, even if observation fails.
                    ready, boundary = boundary, None
                    session(root, proc, ready, stop)
                    continue
            else:
                if previous != "ambiguous":
                    print("Multiple games detected. Waiting for a single instance.", flush=True)
                previous, boundary = "ambiguous", None
        except (OSError, psutil.Error, SystemExit, observe.StorageError) as exc:
            boundary = None
            print(f"Observation unavailable ({type(exc).__name__}): {exc}", flush=True)
            wait(5)
            continue
        wait(1)


class LogOutput:
    def __init__(self, path):
        self.handler = RotatingFileHandler(path, maxBytes=512_000, backupCount=2, encoding="utf8")
        self.handler.setFormatter(logging.Formatter("%(asctime)s %(message)s"))
        self.logger = logging.getLogger("field-care")
        self.logger.setLevel(logging.INFO)
        self.logger.addHandler(self.handler)

    def write(self, text):
        if text.strip():
            self.logger.info("%s", text.rstrip())
        return len(text)

    def flush(self):
        self.handler.flush()


def main():
    import msvcrt

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("shortcut", type=Path, help="Removing this per-user shortcut stops the helper")
    args = parser.parse_args()
    root = args.root.resolve()
    if observe.HOME.resolve().is_relative_to(root) or not args.shortcut.is_file():
        return
    observe.HOME.mkdir(parents=True, exist_ok=True)
    with (observe.HOME / "startup.lock").open("a+b") as lock:
        try:
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError:
            return  # A second invocation must not create a second observer.
        out = LogOutput(observe.HOME / "startup.log")
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            print(f"Field Care V2 helper PID {os.getpid()}", flush=True)
            try:
                supervise(root, lambda: not args.shortcut.is_file())
            except Exception:
                out.logger.exception("Unexpected error. Helper stopped.")
                raise
            print("Helper stopped.", flush=True)


if __name__ == "__main__":
    main()
