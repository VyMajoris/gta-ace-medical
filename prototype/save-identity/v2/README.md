# Can an external JSON file follow a story save?

Throwaway V2 experiment for [Will the proposed save identity survive a rollback and a character switch?](https://github.com/VyMajoris/gta-ace-medical/issues/13). A match changes **only the local simulation**. The observer reads VISE log events and directory metadata, never save file contents. It sends no commands to the game.

## Try the model

Double-click [walkthrough.html](walkthrough.html) for five guided runs and free play. Selecting a tab resets the simulation. Pickups and display names are examples. The page runs entirely in memory.

## Start automatically with offline LMB on Windows

Use Python 3.12+ with Tk, pythonw and psutil. The [V1 probe](../README.md) must still be installed. With the game closed, run this once in PowerShell from this directory, substituting the actual LMB folder.

```powershell
.\Set-AutoStart.ps1 -GameRoot "D:\Example\LarpMoreBetter-0.8.1"
```

The installer copies the four runtime files into `%LOCALAPPDATA%\GTA-ACE-Medical\V2-startup`, adds **GTA ACE Medical V2** to the current user's Windows Startup folder and starts the helper immediately. Launch the game as usual. No launcher edits or administrator privileges are needed. Only the selected installation's `bin\larp.exe` and `bin\larp-znver5.exe` qualify.

The helper records the end of the previous VISE log and the save directory index before launch. It checks for the game once a second. A new process with unchanged slots can use new events even if the first read arrived before the first poll. An existing process, changed revision at attachment or recovery from backup still requires a fresh load. The observer releases the JSON lock and the helper arms again after exit.

Check `%LOCALAPPDATA%\GTA-ACE-Medical\PROTOTYPE-wipe-me\startup.log` for `Armed before launch`, the new process ID, `Pre-launch boundary verified` and the restored revision. If the first read was historical, wait for `Watching live events` and reload when safe. A silent screen alone cannot prove restoration. The helper has a single-instance lock. Do not run another observer or use the test-spend command alongside it.

To stop the helper and disable future starts, run the following command or remove just the **GTA ACE Medical V2** shortcut from `shell:startup`. This leaves the installed code and JSON intact. To update the installed copy, disable it, wait for `Helper stopped` in the log and run the install command again.

```powershell
.\Set-AutoStart.ps1 -Disable
```

## Observe one session manually on Windows

Use Python 3.12+ with the [V1 probe](../README.md) already running. The console needs V1's log events to tell when a load has settled. Double-click [observe.py](observe.py), choose the LMB folder containing `bin` and `data` and wait for `Watching live events`. Alternatively, run this command from this directory.

```powershell
python .\observe.py "D:\Example\LarpMoreBetter-0.8.1"
```

The observer follows the one running `bin\larp.exe` in that installation until it exits. A wait-only Windows handle ties the watch to that instance. Start the observer again for each new game process. Ctrl+C ends observation early. Use `--once` for a single historical scan. Use one observer at a time. Inspect `%LOCALAPPDATA%\GTA-ACE-Medical\PROTOTYPE-wipe-me\save-identity-v2.json`. Its sibling `.previous.json` holds the preceding write. Stop the watcher before moving the scratch folder aside for a fresh run. Keep logs and JSON private.

1. Check `slots` for committed revisions and `candidate` for the requested slot. Existing saves have no inferred kit. A historical title read cannot prove the current revision was present then.
2. For a fresh baseline use **Start a new record** below. To import a known V1 kit instead, use this legacy diagnostic on disposable progress. Verify a labelled V1 save, reload it, and confirm the corresponding V1 marker. Stop the observer. Only when the manual choice, candidate and revision agree, adopt the choice explicitly. Substitute the slot, version and V1 label. This example matches the owner's verified B run.

```powershell
python .\observe.py "D:\Example\LarpMoreBetter-0.8.1" --confirm SARC0007:v1:save-B
```

3. Once matched, a V1 spend changes `live` and preserves the snapshot. During observation a single submission paired with one committed directory change can create a snapshot. The default window is four seconds. When the directory changes first, allow up to 60 seconds for a submission in two cases. The first is v1 in a previously empty manual slot. The second is the direct successor of the exact manual revision loaded and settled live, with a known snapshot and unchanged slot directory. A conflicting change cancels the pending association. Keep V1 and V2 counts aligned before spending.
4. With the watcher running, load a recorded revision. Wait for gameplay and V1 to settle. Inspect the console before pressing any probe keys. Look for the slot, revision and a `Shadow restore` of both counts. The V1 HUD can still say DOUBT. V2 cannot change V1. Unmatched revisions suspend the simulation. Any old `live` counts in the JSON are inactive during a hold.
5. Repeat with a different slot. After restarting the game, start the observer again before manually loading a slot. Reads already in the log at startup are historical. If the observer caught up on an earlier spend and reports a hold with one token while B has two, leave the probe keys alone and reload B. Look for a fresh title read and a restore from one to two after the live marker. Never rename, delete or overwrite real saves to exercise the demo.

## Recover a missing record

The Windows observer uses Python's Tk companion window. Alt+Tab to **Field Care** after a fresh load settles on a known protagonist. A matching record restores silently. An identified revision without a record offers these choices.

- **Review earlier record** previews both counts from an older version of the same save directory. **Confirm restore** copies them to the current revision and records the source. The earlier record stays intact.
- **Start a new record** previews four tokens per protagonist. **Confirm new record** binds these starting counts to this revision only. A copied save in a new directory has no earlier records.
- **Continue without medical simulation**, Escape or closing the window leaves spending and snapshot creation disabled. Reload to try again. The review screen defaults to **Back**. A new load, protagonist change or revision change invalidates a pending choice.

The time shown comes from the version directory and is only a visual aid. An ambiguous identity or historical read cannot open recovery. For a new campaign, first establish a distinct save and load it with the observer running. Use `--no-ui` for unattended observation. This and `--once` leave unmatched saves on hold.

At startup, a missing or damaged primary can recover validated snapshots from the preceding JSON. V2 preserves a damaged original as `.invalid-*.json` and requires a fresh load. Incompatible profiles or schemas and unrecoverable corruption stop observation. If both files are absent, V2 starts empty and waits for identification. Before writing, the observer checks the primary's file ID, size and modification time. An unexpected change stops observation. Still use only one writer.

Run `python -B -m unittest -v` here. The synthetic suite covers fresh and deferred choices, copies and renames, changes during confirmation, autosaves and damaged records. The Tk controls were also exercised with disposable records.

For a live check, load a previously unbound manual revision with no earlier snapshot. Confirm a new record and verify J4/L4 in the JSON. Next load an unbound overwrite with a known earlier version. Review and confirm that version, then check both records and the source link. Finally load an already bound save with different counts and verify automatic restoration without a prompt. Load only when safe to lose unsaved progress. Leave V1's keys alone.

## Spend a simulated V2 token with V1 in DOUBT

F7 cycles V1 choices during DOUBT. Leave V1 alone. Check V2 has a settled, matched live read and a recorded kit for the target revision. Stop the existing observer and launch it once with the active player and their expected current count. For example, when Lucia has two tokens, run

```powershell
python .\observe.py "D:\Example\LarpMoreBetter-0.8.1" --spend-token lucia 2
```

This spends one token from the V2 working kit at startup and resumes observation. The original snapshot stays intact. A mismatch, pending save, unverified load or empty kit prevents the spend. This is a diagnostic action. Omit the flag on ordinary launches. Verify the working count dropped to one in the JSON before loading the intended manual save. Check for the exact slot and revision and a transition back to two after the live marker. No V1 confirmation is needed.

## Loading another protagonist's save

A fresh title read can be followed by one character change before the game settles. V2 checks the departing player, waits for the arriving player to match the settled sample and rechecks the exact slot revision. Repeated or conflicting changes leave spending on hold. Switching while a recovery choice is open expires the choice.

To test free switching, stay on a single matched save. Spend one simulated token as one protagonist, switch to the other, spend one there and switch back. Check both counts at every step and confirm the original manual snapshot is unchanged. Loading a different manual save exercises a separate path because it restores both counts from that revision.

## First autosave after a manual load

V1 logs `SAVE-LOST` when it discards its previous queue on entering doubt. The original V2 also suppressed the next submission. This left autosave v706 without a kit even though the manual load had already settled. V2 now clears outstanding pairs on that event and reserves the one-write skip for `SAVE-MERGED`, which announces multiple writes in the following submission. The four-second autosave window is unchanged. Earlier unbound revisions remain unbound.

Run `python -B -m unittest -v test_autosave` from this directory. For a live check, use two bound manual revisions with different kits. Note the latest autosave, load the other manual revision and leave normal gameplay running. Verify a fresh title read, the restored kit and the first new SARC0015 revision in order. Check the JSON snapshot keyed by that revision. A later successful autosave alone cannot prove the first one paired.

**Live regression passed.** Autosave v734 held J4/L1. Loading SARC0007 v1 triggered `SAVE-LOST 29 unresolved` and restored J4/L2. The first subsequent submission paired with v735 in the same observation cycle. The JSON held J4/L2 for that exact revision, retained J4/L1 for v734 and kept all eleven manual revisions unchanged. No manual save or token spend was needed.

## VISE menu time changes

A live, settled match can survive a VISE menu time preset. V2 checks for the logged preset with a valid 24-hour time, a signed jump sampled within one second, and the corresponding clock doubt within 1.5 seconds of the preset. V1 can report lost submissions between the jump and doubt. V2 suspends pairing until the same protagonist settles within eight seconds of the preset and within the first 180 game seconds from the requested time. These are provisional limits. A successful match keeps the working counts, including any spend since the last load. The clock alone cannot select a save.

A competing read, save event, gap, changed directory index or restart breaks that sequence. Historical events cannot clear a hold. For a fresh trial, load a known manual revision and check the live match. Save into a disposable empty slot, verify its new snapshot, then spend once and use a VISE time preset far from the current time. Check for `VISE time change verified` before overwriting only that disposable slot. Compare both revision keys and kit counts. Run `python -B -m unittest -v` in this folder for synthetic checks.

During the retry, Windows denied replacement of the scratch JSON while V2 was following a load. The committed file retained the live title read. Restarting the observer consumed the remaining log and matched that revision. V2 now retries Windows errors 5 and 32 for up to eight attempts per atomic replacement. On persistent failure it stops and keeps the last committed JSON. Use a reader that permits delete sharing when watching the file on Windows.

## Live retry with a VISE preset

The owner loaded the previously bound B revision and created a disposable SARC0010 v1. V2 paired J4/L2 after 6.1 seconds. Following the load and Windows recovery described above, one simulated spend left J4/L1 live. The owner set Noon. V1 reported a backward jump of 22,086 game seconds and clock doubt. V2 verified the preset on settlement, retained SARC0010 and kept J4/L1 through four autosaves.

The owner overwrote the disposable slot once. V2 observed v2 and received confirmation 6.5 seconds later. The original revision key still held J4/L2 and the new key held J4/L1. The ten other manual revisions were unchanged. The observer retained the match after its own restart. Another preset after a paired overwrite was tested in simulation only. An unbound successor cannot use this exception.

**Overwritten revision reload passed.** One V2 spend took Lucia from one token to zero. Autosaves v699 and v700 recorded J4/L0. A fresh title read of SARC0010 v2 followed by settlement restored J4/L1 automatically. The JSON matched the exact revision read, kept v1 at J4/L2 and had no pending write. V1 flagged a backward clock jump during the load. V2 used the new title read to resolve it. This tests a same-session manual reload with simulated counts.

**Full game restart passed.** One further V2 spend left J4/L0 and autosave SARC0015 v704 captured it. The game and observer both exited. A one-time local watcher started a fresh observer without a spend flag on relaunch, before the first title read. V2 matched v704 at J4/L0 despite V1 reporting J4/L1. A later automatic save v705 also held J4/L0. The owner then loaded the 15:27 manual save. V2 matched the exact SARC0010 v2 revision and restored J4/L1 after Lucia settled, with no manual choice. The v1 JSON record retained J4/L2. No manual save revision changed. This covers one offline restart with a live observer. Launching the observer after startup still requires a new read to establish identity.

## What counts as evidence

- One provider per scratch database. Only [committed LMB version directories](https://github.com/larp-more-better/larp-more-better/blob/v0.8.1/crates/larp-hle/src/modules/xgamesave.rs#L1-L18) count. Directory identities use volume, file ID and creation time, plus version name and modification time for revisions. Moving an intact directory to another supported slot on the same volume can retain identity. Copies, transfers across volumes and arbitrary folder names fall outside this guarantee. In-place edits can escape detection.
- [VISE logs accepted reads](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/save_blob.cpp#L512-L534). A subsequent settled event supports a match. Neither proves async completion. Missed reads, delayed or overlapping events, checkpoints and new campaigns remain risks. Both timing windows are provisional. A delayed counter signal could still belong to a different write. Compare the reported offset with the owner's save and inspect the snapshot for the exact new revision.
- The file holds the active kit, slot index, revision snapshots and short trace. Only the trace rolls over. Storage grows without bound for this experiment. The observer atomically replaces its JSON and keeps the preceding copy for recovery. No real health, item pickups or treatments are connected.
- The restart trace showed an autosave read before V1 startup and a manual read of SARC0007. The owner's verified B choice supplied the first kit. Live observation indexed nine slots and paired six successive autosave revisions (506 through 511) with J4/L2. The B snapshot was still present.
- A scratch replay with the captured B read sequence restored J4/L2 from J4/L1 before any V1 verdict. A separate scratch run retained B through 30 autosaves, followed an intact directory rename and held on an unknown copy and overwrite. These are simulations.
- **Live B repeat passed.** The previous timed watch had missed the spend. The session observer caught it up as historical, wrote J4/L1 on hold and kept B at J4/L2. A fresh title read of SARC0007 v1 and a settled Lucia restored both counts to J4/L2 in V2. The JSON showed a live match without a confirmation. V1 still held J4/L1 and reported no guess. This verifies one previously bound revision. Separate playthroughs, a live overwrite and protagonist switching remain unverified.
- **New manual slot, first attempt.** SARC0008 v1 appeared before the delayed submission signal. The original four-second pairing failed. The directory was indexed without a kit. We left it unbound. Scratch runs of the change paired a seven-second delay and declined a 61-second delay, a competing autosave and a seven-second autosave delay.
- **Second new manual slot paired automatically.** The owner saved in another empty slot without probe input. The observer saw SARC0009 v1, then a V1 submission 2.8 seconds later. It wrote a separate J4/L2 snapshot for that exact revision without a baseline import. V1 was still holding J4/L1. The eight original manual revisions remained unchanged. This proves association in one live run. The delay also fit the previous window. A longer live delay still needs validation.
- **Live round trip passed for SARC0009 v1.** A V2-only spend dropped the working kit to J4/L1. A newer autosave (SARC0015 v576) also recorded J4/L1. The owner loaded the automatically registered manual revision and waited without using the probe keys. V2 logged a fresh read and restored J4/L2 on settlement. The JSON was matched with no manual choice. V1 remained at J4/L1 and guessed no match. This validates one automatic save and restore while V2 already knew the starting kit.
- **Overwrite trial setup.** A second V2-only spend from J4/L2 left J4/L1 live while SARC0009 v1 still held J4/L2. Keeping a snapshot cannot undo a GTA overwrite. Scratch checks paired a seven-second delay for a loaded manual revision and refused a 61-second delay, a conflicting autosave, a skipped version and seven-second delays for another slot, an autosave or a historical load.
- **Live overwrite detected while on hold.** After autosave v595, VISE logged a time change to noon. V1 measured a jump of −37,535 game seconds in 27 ms and raised clock-back doubt without a corresponding title read. V2 entered hold. Settling on Lucia alone could not restore the match. The owner overwrote SARC0009. Its directory stayed the same, its revision advanced to v2 and the original v1 JSON snapshot still held J4/L2. The working kit still showed J4/L1. V2 left v2 unbound and had no pending write. A scratch replay reproduced the refusal. A matched control paired the same simulated overwrite with a one-second delay. Live pairing on a matched overwrite remains untested. Verify a fresh read of a bound revision before any new trial and avoid changing time in VISE.
