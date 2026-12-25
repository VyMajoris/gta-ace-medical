"""Throwaway, offline LMB 0.8.1 observer. No game writes. Python 3.12+."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import time
from contextlib import contextmanager, nullcontext
from pathlib import Path
from records import SLOT, StorageError, earlier_records, open_records, recovery_target

HOME = Path(os.getenv("LOCALAPPDATA", Path.home())) / "GTA-ACE-Medical" / "PROTOTYPE-wipe-me"
DB = HOME / "save-identity-v2.json"
READ = re.compile(r"save blob: (" + SLOT + r") read by the title \(read_(?:async|blobs), .*?, (new generation|same load)$")


def tag(value):
    return hashlib.sha256(str(value).encode()).hexdigest()[:24]


def stamp(path):
    # Directory identity only. A rename on the same volume retains the file ID.
    info = path.stat()
    if not info.st_ino:
        raise SystemExit("Directory identifiers unavailable. No safe match.")
    return tag((info.st_dev, info.st_ino, getattr(info, "st_birthtime_ns", 0)))


def inventory(root, dates=None):
    # Exact active layout only. Skip backups, deleted containers and vN.new.
    providers = [p for p in (root / "data").glob("*/saves/*/*")
                 if p.is_dir() and any(re.fullmatch(SLOT + r"~[0-9a-f]+", x.name)
                                       for x in p.iterdir() if x.is_dir())]
    if len(providers) != 1:
        raise SystemExit("Expected one active provider. Refusing to mix profiles.")
    provider = providers[0]
    index = {}
    for folder in provider.iterdir():
        m = re.fullmatch("(" + SLOT + r")~[0-9a-f]+", folder.name)
        if not m or not folder.is_dir() or folder.is_symlink():
            continue
        slot = m[1]
        if slot in index:
            raise SystemExit("Two directories claim " + slot + ". Stopping.")
        versions = [v for v in folder.iterdir() if re.fullmatch(r"v[0-9]+", v.name)
                    and v.is_dir() and not v.is_symlink()]
        if not versions:
            continue
        v = max(versions, key=lambda x: int(x.name[1:]))
        if dates is not None:
            dates[slot] = time.strftime("%Y-%m-%d   %H:%M", time.localtime(v.stat().st_mtime))
        index[slot] = {"version": v.name, "directory": stamp(folder),
                       "revision": tag((stamp(v), v.name, v.stat().st_mtime_ns))}
    return stamp(provider), index


def replace_snapshot(source, target):
    # A Windows reader without delete sharing can briefly block a rename.
    for attempt in range(8):
        try:
            os.replace(source, target)
            return
        except PermissionError as exc:
            if getattr(exc, "winerror", None) not in (5, 32) or attempt == 7:
                raise
            time.sleep(min(.025 * 2**attempt, .4))


def persist(db, protect_backup=False):
    # One local writer, one atomic replacement and one previous good generation.
    tmp = DB.with_suffix(".tmp")
    with tmp.open("w", encoding="utf8") as out:
        json.dump(db, out, indent=2)
        out.flush()
        os.fsync(out.fileno())
    if DB.exists() and protect_backup:
        with DB.with_suffix(f".invalid-{time.time_ns()}.json").open("xb") as saved:
            saved.write(DB.read_bytes())
            saved.flush()
            os.fsync(saved.fileno())
    elif DB.exists():
        backup = DB.with_suffix(".previous.tmp")
        backup.write_bytes(DB.read_bytes())
        replace_snapshot(backup, DB.with_suffix(".previous.json"))
    replace_snapshot(tmp, DB)


def note(db, message):
    db["trace"] = (db["trace"] + [message])[-32:]
    print(message, flush=True)


def remember(db, row, slot, tokens, evidence):
    key = row["revision"]
    if key in db["snapshots"]:
        raise SystemExit("Existing snapshot protected. No replacement.")
    db["snapshots"][key] = dict(row, slot=slot, kit=tokens, evidence=evidence)
    note(db, f"Recorded {slot} {row['version']} {tokens} ({evidence})")


def apply_choice(db, candidate, player, choice):
    # Use object identity so even another load of the same slot invalidates a dialog.
    if not candidate or recovery_target(db) is not candidate or db["player"] != player:
        return False
    slot, row = candidate["slot"], candidate["atRead"]
    if choice == "defer":
        candidate["dismissed"] = True
        note(db, f"Recovery deferred for {slot}. No tokens active.")
        return True
    if choice == "initialize":
        kit = {"jason": 4, "lucia": 4}
        evidence = "player confirmed new record"
    else:
        source = next((s for s in earlier_records(db, candidate) if s["revision"] == choice), None)
        if not source:
            return False
        kit = source["kit"].copy()
        evidence = "player confirmed earlier revision"
    remember(db, row, slot, kit, evidence)
    record = db["snapshots"][row["revision"]]
    record["confirmedBy"] = player
    if choice != "initialize":
        record["sourceRevision"] = choice
    db.update(live=kit.copy(), status="matched", confirmedChoice=None)
    return True


def hold(db, reason):
    db["status"] = "hold"
    db["candidate"] = None
    db["confirmedChoice"] = None
    db["pendingWrite"] = None
    db["commit"] = None
    note(db, reason)


def process(db, line, historical, now):
    read = READ.search(line)
    if read:
        slot, kind = read.groups()
        if kind == "same load" and (db["candidate"] or {}).get("slot") == slot:
            return
        hold(db, f"Title read {slot} ({kind})")
        db["candidate"] = {"slot": slot, "atRead": db["slots"].get(slot),
                           "historical": historical, "settled": False}
        return
    if "ACESAVE " not in line:
        return
    event = line.split("ACESAVE ", 1)[1]
    c = db["candidate"]
    if event.startswith(("GAP load-pending", "UNDETECTED", "WRITE-FAILED", "READ-ERROR", "MANUAL ")):
        hold(db, event.split(" ", 2)[0] + " awaiting new evidence")
    elif event.startswith("START "):
        if db["started"]:
            hold(db, "Script reloaded")
        db["started"] = True
    elif event.startswith("DOUBT ") and (not c or c["settled"]):
        hold(db, "Unpaired transition")
    elif event.startswith(("READY ", "SWITCH ", "SETTLED ")):
        who = event.split()[1].split(">")[-1]
        if event.startswith("SWITCH "):
            db.update(commit=None, pendingWrite=None)
            if c and db["status"] == "hold":
                # Loading another character's save can report SWITCH before SETTLED.
                # A recovery choice already shown to the old player must expire.
                if (c["settled"] or c.get("loadingPlayer") or c["historical"]
                        or event.split()[1] != f"{db['player']}>{who}"):
                    hold(db, "Player changed during identification. Reload to retry.")
                else:
                    c["loadingPlayer"] = who
                    note(db, f"Awaiting {who} settlement for {c['slot']}")
        db["player"] = who if who in ("jason", "lucia") else None
        if not db["player"]:
            hold(db, "Unrecognized protagonist")
        elif c and event.startswith("SETTLED ") and not c["settled"]:
            if c.pop("loadingPlayer", who) != who:
                hold(db, "Conflicting players during load. Reload to retry.")
                return
            c["settled"] = True
            row = db["slots"].get(c["slot"])
            if not row or row != c["atRead"]:
                hold(db, "Revision unavailable or changed during load")
                return
            snap = db["snapshots"].get(row["revision"])
            if (not c["historical"] and snap and snap["directory"] == row["directory"]
                    and snap["version"] == row["version"]):
                previous = db["live"]
                db["live"] = snap["kit"].copy()
                db["status"] = "matched"
                note(db, f"Shadow restore {c['slot']} {row['version']} from {previous} to {db['live']}")
            elif recovery_target(db):
                note(db, f"Recovery available for {c['slot']} {row['version']}. No tokens active.")
            else:
                note(db, f"Settled {c['slot']}. Hold until verified.")
    elif event.startswith("VERDICT "):
        db.update(commit=None, pendingWrite=None)
        m = re.search(r"picked=#(\d+):(save-[AB]) .*?kit=J([0-4])/L([0-4])", event)
        if c and c["settled"] and m:
            db["confirmedChoice"] = {"label": m[2], "kit": {"jason": int(m[3]), "lucia": int(m[4])}}
            note(db, "V1 choice observed. No automatic import.")
        elif "picked=new-game" in event:
            hold(db, "New story")
    elif event.startswith("SPEND "):
        db["commit"] = None
        db["confirmedChoice"] = None
        m = re.fullmatch(r"SPEND (jason|lucia) kit=J([0-4])/L([0-4])", event)
        if m and db["status"] == "matched" and db["player"] == m[1]:
            expected = db["live"].copy()
            expected[m[1]] -= 1
            if expected == {"jason": int(m[2]), "lucia": int(m[3])}:
                db["live"] = expected
                note(db, f"{'Historical' if historical else 'Live'} spend {expected}")
                return
        hold(db, "Unmatched spend")
    elif event.startswith(("SAVE-MERGED", "SAVE-LOST")):
        db["commit"] = None
        db["pendingWrite"] = None
        # SAVE-LOST discards V1's older queue. Only SAVE-MERGED announces
        # that the following submission represents multiple writes.
        if event.startswith("SAVE-MERGED"):
            db["skipWrite"] = True
    elif event.startswith(("SAVE #", "SAVE-HELD ")):
        skip = db["skipWrite"]
        db["skipWrite"] = False
        if historical or db["status"] != "matched" or skip:
            return
        if event.startswith("SAVE #"):
            kit = db["live"]
            if not event.endswith(f"kit=J{kit['jason']}/L{kit['lucia']}"):
                hold(db, "V1 and shadow kit disagree")
                return
        if db["pendingWrite"]:
            db.update(commit=None, pendingWrite=None)
            note(db, "Overlapping submissions. No snapshot.")
            return
        db["pendingWrite"] = {"kit": db["live"].copy(), "time": now}


MENU_TIME = re.compile(r"\[INFO\] \[vise-menu\] Time: [^()]+ \(([01]\d|2[0-3]):([0-5]\d)\)")


def known_source(db, row):
    """The loaded revision or a paired overwrite of its original slot directory."""
    c = db.get("candidate")
    if not row or not c or not c.get("atRead") or row["directory"] != c["atRead"]["directory"]:
        return False
    snap = db["snapshots"].get(row["revision"])
    if not snap:
        return False
    if row == c["atRead"]:
        return True
    return (snap.get("slot") == c["slot"] and snap.get("directory") == row["directory"]
            and snap.get("version") == row["version"]
            and snap.get("evidence") == "paired submission and observed directory"
            and int(row["version"][1:]) > int(c["atRead"]["version"][1:]))


def clock_event(db, line, change, now):
    """Correlate only consecutive live events. Never infer a slot from a clock."""
    menu = MENU_TIME.fullmatch(line)
    c = db.get("candidate")
    if menu and db["status"] == "matched" and c and c["settled"] and not c["historical"]:
        if db.get("commit") or db["pendingWrite"] or not known_source(db, db["slots"].get(c["slot"])):
            return None
        return dict(start=now, target=int(menu[1])*3600 + int(menu[2])*60,
                    candidate=c, player=db["player"], skip=db["skipWrite"], stage="jump")
    if not change:
        return None
    event = line.partition("ACESAVE ")[2]
    stage = change["stage"]
    elapsed = now - change["start"]
    if stage == "jump":
        jump = re.fullmatch(r"CLOCK-JUMP ([+-])\d+ after (\d+)ms", event)
        if jump and elapsed <= 1.5 and int(jump[2]) <= 1000:
            change.update(stage="doubt", reason="clock-back" if jump[1] == "-" else "clock-forward")
            return change
    elif stage == "doubt" and elapsed <= 1.5:
        # V1 may discard previously held submissions as it enters doubt.
        if re.fullmatch(r"SAVE-LOST \d+ unresolved", event) and not change.get("lost"):
            change["lost"] = True
            return change
        if event == "DOUBT " + change["reason"]:
            change["stage"] = "settle"
            return change
    elif stage == "settle" and elapsed <= 8:
        settled = re.fullmatch(r"SETTLED (lucia|jason) clock=(\d+) .+", event)
        if (settled and settled[1] == change["player"] == db["player"]
                and (int(settled[2]) - change["target"]) % 86400 <= 180):
            # Keep the working kit, including spends since the original title read.
            db.update(candidate=change["candidate"], status="matched", skipWrite=change["skip"])
            note(db, f"VISE time change verified. Retained {change['candidate']['slot']} and working kit")
    return None


def process_batch(db, lines, current, historical, now, change):
    # The menu evidence lives only in this watcher, never across a restart.
    continuous = not historical and current == db["slots"]
    if not continuous or (change and now - change["start"] > 8):
        change = None
    for line in lines:
        if continuous:
            change = clock_event(db, line, change, now)
        c = db.get("candidate")
        if c and not c["settled"] and current.get(c["slot"]) != c["atRead"]:
            hold(db, "Revision changed before settlement")
        if change and change["stage"] == "settle":
            hold(db, "VISE time change pending settlement")
        else:
            process(db, line, historical, now)
    reconcile(db, current, now)
    return change


def reconcile(db, current, now):
    before = db["slots"]
    db["slots"] = current
    changed = [s for s in current if before.get(s) != current[s]]
    missing = before.keys() - current.keys()
    for s in missing:
        note(db, f"{s} no longer present. History retained.")
    for s in changed:
        row = current[s]
        old = next((k for k in missing if before[k] == row), None)
        if old:
            note(db, f"Directory moved {old} to {s}. Same revision.")
        else:
            note(db, f"Observed {s} {row['version']}")
    c = db["candidate"]
    if c and db["status"] == "hold" and current.get(c["slot"]) != c["atRead"]:
        hold(db, "Recovery target changed. Reload to retry.")
    elif c and c["slot"] in missing:
        hold(db, "Source removed or moved")
    pending = db["pendingWrite"]
    if pending and now - pending["time"] > 4:
        db["pendingWrite"] = None
        note(db, "Submission expired without a unique commit")
    # A manual revision may land while VISE waits for the save menu to close.
    seen = db.get("commit")
    if seen and now - seen["time"] > seen["window"]:
        note(db, f"Expired {seen['slot']} after {seen['window']}s without a submission")
        db["commit"] = None
    if changed or missing:
        if missing or len(changed) != 1 or db.get("commit") or db["status"] != "matched":
            if db.get("commit") or db.get("pendingWrite"):
                note(db, "Conflicting directory observations. No snapshot.")
            db.update(pendingWrite=None, commit=None)
            return
        slot = changed[0]
        row, prev = current[slot], before.get(slot)
        if prev and (row["directory"] != prev["directory"] or
                     int(row["version"][1:]) != int(prev["version"][1:]) + 1):
            db.update(pendingWrite=None, commit=None)
            note(db, "Discontinuous revision. No snapshot.")
            return
        fresh = prev is None and slot != "SARC0015" and row["version"] == "v1"
        # Allow a delayed signal for the direct successor of the loaded manual save.
        loaded = (prev is not None and slot != "SARC0015" and c is not None
                  and c["slot"] == slot and c["settled"] and not c["historical"]
                  and known_source(db, prev))
        db["commit"] = {"slot": slot, "time": now, "window": 60 if fresh or loaded else 4,
                        "row": row, "kit": db["live"].copy()}
    if db.get("commit") and db["pendingWrite"]:
        commit, signal = db["commit"], db["pendingWrite"]
        slot = commit["slot"]
        row = current[slot]
        if row != commit["row"] or commit["kit"] != signal["kit"] or signal["kit"] != db["live"]:
            note(db, "Kit or revision changed during pairing. No snapshot.")
        elif row["revision"] not in db["snapshots"]:
            delay = signal["time"] - commit["time"]
            note(db, f"{slot} submission relative to directory {delay:+.1f}s")
            remember(db, row, slot, signal["kit"], "paired submission and observed directory")
        db.update(pendingWrite=None, commit=None)


def spend_test_token(db, who, count):
    """Change the V2 working kit once. V1 may still be waiting for a choice."""
    c = db.get("candidate") or {}
    if (db["status"] != "matched" or not c.get("settled") or c.get("historical")
            or db["player"] != who or db.get("pendingWrite") or db.get("commit")
            or not db["live"] or db["live"].get(who) != count or count <= 0):
        raise SystemExit("V2 spend refused. Check the settled player, current count and pending saves.")
    before = db["live"]
    db["live"] = {**before, who: count - 1}
    note(db, f"V2 test spend {who} from {before} to {db['live']}")


@contextmanager
def follow_game(root):
    """Hold one wait-only handle for this LMB instance, even if its PID is later reused."""
    import _winapi as win

    exe = root / "bin" / "larp.exe"
    lookup = ("Get-Process -Name larp -ErrorAction SilentlyContinue | "
              "Where-Object { $_.Path -eq $env:ACE_LMB_EXE } | "
              "Select-Object -ExpandProperty Id")
    ids = subprocess.check_output(
        ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", lookup],
        env={**os.environ, "ACE_LMB_EXE": str(exe)},
        creationflags=subprocess.CREATE_NO_WINDOW, text=True,
    ).split()
    if len(ids) != 1:
        raise SystemExit("Start one game from the selected folder or use --once.")
    handle = win.OpenProcess(win.SYNCHRONIZE, False, int(ids[0]))
    try:
        print(f"Watching larp.exe PID {ids[0]} until game exit", flush=True)
        yield lambda: win.WaitForSingleObject(handle, 0) == win.WAIT_OBJECT_0
    finally:
        win.CloseHandle(handle)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, nargs="?", help="LMB directory containing bin and data")
    parser.add_argument("--once", action="store_true", help="scan once instead of following the running game")
    parser.add_argument("--no-ui", action="store_true", help="leave unbound saves on hold without a window")
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--confirm", help="once only, adopt owner-verified V1 choice e.g. SARC0007:v1:save-B")
    action.add_argument("--spend-token", nargs=2, metavar=("PLAYER", "CURRENT_COUNT"),
                        help="spend one simulated V2 token at startup, then watch")
    args = parser.parse_args()
    if args.spend_token and (args.once or args.spend_token[0] not in ("lucia", "jason")
                             or args.spend_token[1] not in ("1", "2", "3", "4")):
        parser.error("--spend-token requires live mode, a player and their expected count (1-4)")
    if not args.root:
        from tkinter import filedialog
        folder = filedialog.askdirectory(title="Select the LMB folder containing bin and data")
        if not folder:
            return
        args.root = Path(folder)
    root = args.root.resolve()
    if HOME.resolve().is_relative_to(root):
        raise SystemExit("Output must be outside LMB.")
    panel = None
    if not args.once and not args.no_ui:
        from recovery_ui import RecoveryPanel
        panel = RecoveryPanel()
    try:
        with (nullcontext(None) if args.once else follow_game(root)) as exited:
            observe(root, args, exited, panel)
    except (StorageError, OSError) as exc:
        if panel:
            panel.error(str(exc) if isinstance(exc, StorageError) else "Storage unavailable. Check file access.")
        raise SystemExit(str(exc)) from exc


def observe(root, args, exited, panel=None):
    HOME.mkdir(parents=True, exist_ok=True)
    with (HOME / "observer.lock").open("a+b") as lock:
        if os.name == "nt":
            import msvcrt
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        watch(root, args, exited, panel)


def record_stamp():
    try:
        info = DB.stat()
    except FileNotFoundError:
        return None
    return info.st_ino, info.st_size, info.st_mtime_ns


def log_position(log, stream):
    pos = stream.tell()
    stream.seek(max(0, pos - 256))
    return dict(file=stamp(log), offset=pos, tail=tag(stream.read(min(pos, 256))))


def watch(root, args, exited, panel):
    profile, current = inventory(root)
    expected = record_stamp()
    db, reset, protect_backup = open_records(DB, profile, current)
    launch = getattr(args, "launch", None)
    if launch and launch.profile != profile:
        raise StorageError("Save provider changed since the observer was armed.")
    if reset:
        hold(db, reset)
    elif db["status"] == "hold" and db["candidate"]:
        db["candidate"]["historical"] = True
    if hasattr(args, "launch"):
        # The automatic helper spans processes. Never carry a match between them.
        hold(db, "New game session. Waiting for a title read.")
        db.update(started=False, player=None, skipWrite=False,
                  cursor=launch.cursor if launch else None)
    log = root / "bin" / "vise.log"
    first = True
    change = None
    while True:
        if exited and exited():
            print("Game exited. Observer stopped.", flush=True)
            break
        now = time.monotonic()
        try:
            dates = {}
            p, current = inventory(root, dates)
            if p != profile:
                raise SystemExit("Provider changed.")
            with log.open("rb") as f:
                cursor = db["cursor"]
                if cursor:
                    f.seek(max(0, cursor["offset"] - 256))
                rotated = not cursor or cursor["file"] != stamp(log) or tag(f.read(min(256, cursor["offset"]))) != cursor["tail"]
                if rotated:
                    change = None
                    hold(db, "New log. Waiting for a title read.")
                    db.update(started=False, skipWrite=False, player=None)
                    f.seek(0)
                    # While following a new game process we can observe its first load live.
                offset = f.tell()
                chunk = f.read()
                chunk = chunk[:chunk.rfind(b"\n") + 1]
                f.seek(offset + len(chunk))
                next_cursor = log_position(log, f)
        except (FileNotFoundError, PermissionError):
            change = None
            if panel:
                panel.cancel()
            if args.once:
                raise
            time.sleep(.5)
            continue
        # Only a pre-launch log boundary and unchanged slot index can make the
        # very first batch live. A late start still needs a fresh title read.
        historical = first and not (launch and launch.slots == current and not protect_backup)
        if first:
            if not historical:
                note(db, "Pre-launch boundary verified. Watching from game startup.")
            else:
                note(db, "Historical scan" if args.once else "Starting observer. Catching up on historical events.")
            if args.spend_token and (db.get("pendingWrite") or db.get("commit")):
                raise SystemExit("Pending save. Resume normal observation before a V2 test spend.")
            db["commit"] = None
            db["pendingWrite"] = None
            if db["slots"] != current:
                c = db["candidate"]
                if c and c["atRead"] != current.get(c["slot"]):
                    hold(db, "Source changed outside the observation window")
                db["slots"] = current
        lines = [x.strip() for x in chunk.decode("utf8", "replace").splitlines()
                 if "ACESAVE " in x or "save blob:" in x or "[vise-menu] Time:" in x]
        dirty = rotated or first or bool(lines) or db["slots"] != current
        waiting = bool(db.get("commit") or db["pendingWrite"])
        change = process_batch(db, lines, current, historical, now, change)
        db["cursor"] = next_cursor
        choice = panel.take() if panel else None
        applied = False
        if choice and not first and not rotated and not exited():
            applied = apply_choice(db, *choice)
            dirty |= applied
        if first and args.spend_token:
            if exited():
                return
            spend_test_token(db, args.spend_token[0], int(args.spend_token[1]))
        if args.confirm:
            c, picked = db["candidate"], db["confirmedChoice"]
            if not c or not picked or not c["settled"] or not c["atRead"] or c["atRead"] != current.get(c["slot"]):
                raise SystemExit("No matching settled choice.")
            row = c["atRead"]
            if args.confirm != f"{c['slot']}:{row['version']}:{picked['label']}":
                raise SystemExit("Choice mismatch.")
            remember(db, row, c["slot"], picked["kit"], "owner verified V1 choice")
            db.update(live=picked["kit"].copy(), status="matched", confirmedChoice=None)
            args.confirm = None
        if dirty or (waiting and not db.get("commit") and not db["pendingWrite"]):
            if record_stamp() != expected:
                raise StorageError("The JSON changed outside V2. Check it before restarting the observer.")
            persist(db, protect_backup)
            expected = record_stamp()
            protect_backup = False
            if dirty:
                active = (db["candidate"] or {}).get("slot", "unknown")
                kit = db["live"] if db["status"] == "matched" else "inactive"
                print(f"{len(current)} slots | {active} | {db['status']} | {kit} | {len(db['snapshots'])} snapshots", flush=True)
        if args.once:
            break
        if first:
            print("Watching live events", flush=True)
        first = False
        if panel:
            panel.sync(db, dates, choice, applied)
            panel.wait(.4)
        else:
            time.sleep(.4)


if __name__ == "__main__":
    main()
