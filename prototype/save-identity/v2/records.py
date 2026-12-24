"""Validate external token records. Never infer a kit from an unverified load."""
import json
import re
from pathlib import Path

SLOT = r"SARC00(?:0[0-9]|1[0-5])"


class StorageError(Exception):
    """Stop the observer without touching an incompatible or unverified database."""


def valid_kit(kit):
    return (isinstance(kit, dict) and kit.keys() == {"jason", "lucia"}
            and all(type(n) is int and 0 <= n <= 4 for n in kit.values()))


def valid_row(row):
    return (isinstance(row, dict) and re.fullmatch(r"v\d{1,12}", str(row.get("version")))
            and all(isinstance(row.get(k), str) and re.fullmatch("[0-9a-f]{24}", row[k])
                    for k in ("directory", "revision")))


def read_valid(path, profile):
    data = json.loads(path.read_text(encoding="utf8"))
    if not isinstance(data, dict):
        raise ValueError("Invalid record")
    if "schema" in data and data["schema"] != 2:
        raise StorageError("Unsupported record version. Update V2 before opening this file.")
    if "provider" in data and data["provider"] != profile:
        raise StorageError("The record belongs to another profile. Select its original installation.")
    if not {"schema", "provider", "snapshots", "slots", "live", "trace", "cursor",
            "status", "candidate", "player", "skipWrite", "started", "pendingWrite",
            "commit", "confirmedChoice"} <= data.keys():
        raise ValueError("Incomplete record")
    if not isinstance(data["snapshots"], dict) or not isinstance(data["slots"], dict):
        raise ValueError("Invalid index")
    for slot, row in data["slots"].items():
        if not re.fullmatch(SLOT, slot) or not valid_row(row):
            raise ValueError("Invalid slot")
    for key, snap in data["snapshots"].items():
        if (not valid_row(snap) or key != snap["revision"] or not valid_kit(snap.get("kit"))
                or not re.fullmatch(SLOT, str(snap.get("slot")))):
            raise ValueError("Invalid snapshot")
        if "sourceRevision" in snap:
            if not isinstance(snap["sourceRevision"], str):
                raise ValueError("Invalid source revision")
            source = data["snapshots"].get(snap["sourceRevision"])
            if (not valid_row(source) or source["directory"] != snap["directory"]
                    or int(source["version"][1:]) >= int(snap["version"][1:])
                    or source.get("kit") != snap["kit"]):
                raise ValueError("Invalid recovery history")
    c = data["candidate"]
    if c is not None and (not isinstance(c, dict) or not re.fullmatch(SLOT, str(c.get("slot")))
                          or type(c.get("historical")) is not bool or type(c.get("settled")) is not bool
                          or not (c.get("atRead") is None or valid_row(c["atRead"]))):
        raise ValueError("Invalid load")
    if data["status"] == "matched":
        if (not c or not c["settled"] or not valid_row(c.get("atRead")) or not valid_kit(data["live"])
                or data["player"] not in ("jason", "lucia")):
            raise ValueError("Invalid active record")
        row = c["atRead"]
        active = data["snapshots"].get(row["revision"])
        if not active or any(row[k] != active[k] for k in ("directory", "version")):
            raise ValueError("Active revision does not match the recorded save")
    elif data["status"] != "hold":
        raise ValueError("Invalid status")
    if data["live"] is not None and not valid_kit(data["live"]):
        raise ValueError("Invalid working kit")
    cursor = data["cursor"]
    if cursor is not None and (not isinstance(cursor, dict) or type(cursor.get("offset")) is not int
                               or not 0 <= cursor["offset"] < 2**63
                               or not all(isinstance(cursor.get(k), str) for k in ("file", "tail"))):
        raise ValueError("Invalid log position")
    if not isinstance(data["trace"], list) or data["player"] not in (None, "jason", "lucia"):
        raise ValueError("Invalid player or trace")
    picked = data["confirmedChoice"]
    if picked is not None and (not isinstance(picked, dict) or picked.get("label") not in ("save-A", "save-B")
                               or not valid_kit(picked.get("kit"))):
        raise ValueError("Invalid V1 confirmation")
    if any(type(data[k]) is not bool for k in ("skipWrite", "started")):
        raise ValueError("Invalid observer flags")
    return data


def open_records(path: Path, profile, current):
    """Return database, reason to reset identity, and whether to protect the backup."""
    previous = path.with_suffix(".previous.json")
    blank = dict(schema=2, provider=profile, slots=current, snapshots={}, live=None,
                 trace=[], cursor=None, player=None, started=False, skipWrite=False)
    if not path.exists() and not previous.exists():
        return blank, "New token database", False
    try:
        return read_valid(path, profile), None, False
    except (FileNotFoundError, ValueError, RecursionError):
        pass
    try:
        backup = read_valid(previous, profile)
    except (FileNotFoundError, ValueError, RecursionError) as exc:
        raise StorageError("No valid backup. Preserve the files and restore a verified copy.") from exc
    # Never resume the older working kit or log cursor from a backup.
    blank["snapshots"] = backup["snapshots"]
    return blank, "Recovered validated backup. Reload a save to identify the active record.", True


def recovery_target(db):
    c = db.get("candidate")
    if (db.get("status") != "hold" or not c or c.get("historical") or not c.get("settled")
            or db.get("player") not in ("jason", "lucia") or c.get("dismissed")
            or db.get("commit") or db.get("pendingWrite")):
        return None
    row = db["slots"].get(c["slot"])
    if not row or row != c["atRead"] or row["revision"] in db["snapshots"]:
        return None
    return c


def earlier_records(db, c):
    row = c["atRead"]
    eligible = [snap for snap in db["snapshots"].values()
                if snap["directory"] == row["directory"]
                and int(snap["version"][1:]) < int(row["version"][1:])]
    return sorted(eligible, key=lambda snap: int(snap["version"][1:]), reverse=True)
