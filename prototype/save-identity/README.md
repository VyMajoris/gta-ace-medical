# Can we tell which save is loaded?

Throwaway probe for [Will the proposed save identity survive a rollback and a character switch?](https://github.com/VyMajoris/gta-ace-medical/issues/13). Offline LMB 0.8.1, VISE 0.9.8, game 1.0.2.1. The owner ran V1 as Lucia. Manual restores worked across restart, but the clock heuristic produced conflicting matches and V1 lost a labelled marker after 24 newer submissions.

See [V2, the external slot observer](v2/README.md) for the follow-up. It reads V1 events and LMB directory metadata. It has its own JSON file. V1 still controls the original HUD.

[Open the offline walkthrough](walkthrough.html) by downloading the file and double-clicking it. Try **Identical clues** first. The browser simulates the two slots, including the player's knowledge of which was loaded. It cannot tell us whether LMB will signal a load. The [original probe](https://github.com/VyMajoris/gta-ace-medical/tree/b3efbf9d5fb1c3e67a47c3be0effdc05acc6f523/prototype/save-identity) supplies the token and matching logic.

Each protagonist gets four pretend tokens. You save, spend some, then load an older save. The probe privately guesses which save came back and asks you. Your answer decides the tokens and shows whether the guess was right.

It reads the game and writes only its own VISE storage file. It never changes health, money, inventory or story saves, and never calls VISE's story-save payload functions. Your own saving and loading still has normal consequences, so **use slots you can afford to lose**.

## Set up

1. Keep the medical screen closed. Check that the temporary bleeding writer is absent before using F7. This version leaves the hit probe’s F8 and F9 bindings free. The script uses the bundled sprite renderer when HUD callbacks are unavailable.
2. Copy `ace_save_probe.luau` into `bin/scripts` and start story mode. Look for the **ACE SAVE** panel, or `ACESAVE START` in `bin/vise.log` if the panel does not draw.

| Key | Normally | When asked which save this is |
| --- | --- | --- |
| F2 | Choose the step you are about to do | Same |
| F7 | Spend one token | Next choice |
| F4 | Mark the step in the log | Confirm after choosing |
| END | Hide or show the panel | Same |

On the owner's build F4 also opens the VISE menu. Backspace closes it. Another script uses F3.

## Play through

Answer from what **you** did. The menu starts with no selection. F7 cycles the choices, including recorded saves, keeping the current tokens if no load happened, and starting fresh for a new story. F4 accepts the highlighted choice. If unsure, leave the question open. Tokens displayed while waiting belong to the last confirmed state. If the panel does not ask after a load, choose the matching load step with F2 and press F4. That records a missed load.

1. Choose step `save-A`, then save manually in one slot. Check the panel recorded it. If the counter is unavailable, press F4 once after the save completes to mark it manually. A manual mark cannot prove detection.
2. Spend two tokens. Play for a few minutes. Choose `save-B` and save in a second slot.
3. Switch protagonist. Spend one token. Check the other protagonist's count did not change.
4. Load A. Answer the question. Both should have four tokens.
5. Load B. The first protagonist should have two and the other four.
6. Spend one more **without saving**. Quit the game fully, restart and load B. The unsaved spend should be gone.

## Optional cases on disposable progress

An autosave can replace previous progress. Skip anything that could affect a save you need.

1. Trigger an autosave, play on, then load it. It is listed as `auto?`.
2. Fail a mission and retry its checkpoint. Note whether the panel asks. If it does, pick **No load happened** only if you want to keep the current tokens.
3. Sleep or skip time if you can. This checks for a false alarm. Pick **No load happened**.
4. For an isolated new story, pick **New story** only when you have deliberately started fresh. The probe retains earlier marker history.

Keep the log local. Summarize the `ACESAVE` verdicts before the next launch in case the log is replaced. The external record includes the simulated counts, game clock, protagonist and in-game bank reading. The probe logs availability and changes without the balance. To stop, move the script out of `bin/scripts`. To start over while the script is unloaded, move its `.data/ace_save_probe.json` aside.

## Read the result

A guess needs the same protagonist, a game clock within three game minutes and the same bank balance. Exactly one match counts. These limits are starting assumptions.

| Verdict | Meaning |
| --- | --- |
| `match` | The guess was the save you picked. |
| `same-kit` | A different entry, but identical tokens. |
| `WRONG` | A confident wrong guess. One of these rules out automatic matching as designed. |
| `incomplete` | A single possible match lacked a bank reading. Ask the player. |
| `ambiguous` | Several saves fit. Asking was necessary. |
| `missed` | You picked a recorded save that the guess did not find. Review the initial clock reading. The logged differences at confirmation can include time spent choosing. |
| `none-ok` | No save fit, and you picked none. |

`UNDETECTED` means a load gave no signal at all. That is the most serious result, because the mod would not know to ask. `CLOCK-JUMP`, `GAP`, `PED-CHANGE` and `BANK` show what each event looked like.

## Proposed fallback, for the owner to approve

When identity is unclear, stop spending (and later bleeding), ask the player to pick a snapshot, and never apply the newest one silently. The probe behaves this way after every start or suspected load, even when its guess is unique. Saves made before the answer are held, then recorded with the chosen tokens. If a second load comes first, they are dropped and logged as `SAVE-LOST`.

## Limits

- The save counter reports accepted submissions. It does not prove a save finished or name its slot.
- Saves made while the script is absent are unknown to it. Only the latest 24 are kept.
- A deleted storage file looks like a first run.
- A load to nearly the same game time may give no clock signal. When a load goes unnoticed the kit can remain stale until the player reports it. The walkthrough assumes the load is noticed.
- A save label is a manual intention. Another submission such as an autosave can take the label. Counter jumps greater than one are logged and represented by only one snapshot.
- Checkpoints and New Game require independent observations. A confirmation alone only demonstrates manual recovery.

`tests/run.sh path/to/luau` runs the script against a simulated host (checked with Luau 0.751). It covers rollback, switching, restart, ambiguity, failed writes and damaged records. It cannot show how GTA behaves.
