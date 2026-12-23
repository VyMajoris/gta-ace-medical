# Can we tell which save is loaded?

Throwaway probe for [Will the proposed save identity survive a rollback and a character switch?](https://github.com/VyMajoris/gta-ace-medical/issues/13). Offline LMB 0.8.1, VISE 0.9.8, game 1.0.2.1. **Not yet run in the game.**

Each protagonist gets four pretend tokens. You save, spend some, then load an older save. The probe privately guesses which save came back and asks you. Your answer decides the tokens and shows whether the guess was right.

It reads the game and writes only its own VISE storage file. It never changes health, money, inventory or story saves, and never calls VISE's story-save payload functions. Your own saving and loading still has normal consequences, so **use slots you can afford to lose**.

## Set up

1. Move `ace_hit_probe.luau` out of LMB's `bin/scripts`. It uses the same keys.
2. Copy `ace_save_probe.luau` into `bin/scripts` and start story mode. Look for the **ACE SAVE** panel, or `ACESAVE START` in `bin/vise.log` if the panel does not draw.

| Key | Normally | When asked which save this is |
| --- | --- | --- |
| F6 | Choose the step you are about to do | Same |
| F7 | Spend one token | Next choice |
| F8 | Mark the step in the log | Confirm |
| F9 | Hide or show the panel | Same |

## Play through

Answer from what **you** did. If the panel does not ask after a load, choose the matching load step with F6 and press F8. That records a missed load.

1. Choose step `save-A`, then save manually in one slot. Check the panel recorded it.
2. Spend two tokens. Play for a few minutes. Choose `save-B` and save in a second slot.
3. Switch protagonist. Spend one token. Check the other protagonist's count did not change.
4. Load A. Answer the question. Both should have four tokens.
5. Load B. The first protagonist should have two and the other four.
6. Spend one more **without saving**. Quit the game fully, restart and load B. The unsaved spend should be gone.
7. Trigger an autosave, play on, then load it. It is listed as `auto?`.
8. Fail a mission and retry its checkpoint. Note whether the panel asks. If it does, pick **No load happened** only if you want to keep the current tokens.
9. Sleep or skip time if you can. This checks for a false alarm. Pick **No load happened**.
10. Start a New Game last. Pick **New story**.

Copy the `ACESAVE` lines before the next launch in case the log is replaced. Share only those lines, since the full log has unrelated content. They include your in-game bank balance. To stop, move the script out of `bin/scripts`. To start over, also delete `.data/ace_save_probe.json` in that folder.

## Read the result

A guess needs the same protagonist, a game clock within three game minutes and the same bank balance. Exactly one match counts. These limits are starting assumptions.

| Verdict | Meaning |
| --- | --- |
| `match` | The guess was the save you picked. |
| `same-kit` | A different entry, but identical tokens. |
| `WRONG` | A confident wrong guess. One of these rules out automatic matching as designed. |
| `ambiguous` | Several saves fit. Asking was necessary. |
| `missed` | You picked a recorded save that the guess did not find. Check `dclock` and `dbank`. |
| `none-ok` | No save fit, and you picked none. |

`UNDETECTED` means a load gave no signal at all. That is the most serious result, because the mod would not know to ask. `CLOCK-JUMP`, `GAP`, `PED-CHANGE` and `BANK` show what each event looked like.

## Proposed fallback, for the owner to approve

When identity is unclear, stop spending (and later bleeding), ask the player to pick a snapshot, and never apply the newest one silently. The probe behaves this way after every start or suspected load, even when its guess is unique. Saves made before the answer are held, then recorded with the chosen tokens. If a second load comes first, they are dropped and logged as `SAVE-LOST`.

## Limits

- The save counter reports accepted submissions. It does not prove a save finished or name its slot.
- Saves made while the script is absent are unknown to it. Only the latest 24 are kept.
- A deleted storage file looks like a first run.
- A load to nearly the same game time may give no clock signal.

`tests/run.sh path/to/luau` runs the script against a simulated host (checked with Luau 0.751). It covers rollback, switching, restart, ambiguity, failed writes and damaged records. It cannot show how GTA behaves.
