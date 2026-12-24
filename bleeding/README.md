# Bleeding trial

[Can scripted bleeding preserve GTA healing, armor and genuine hits?](https://github.com/VyMajoris/gta-ace-medical/issues/17) tests [the shared health decision](https://github.com/VyMajoris/gta-ace-medical/issues/8#issuecomment-8000104915). Disposable experiment for offline LMB 0.8.1, VISE 0.9.8, game 1.0.2.1. No production integration or story save access. A real HP change can affect gameplay and autosaves.

## Without the game

In PowerShell run `.\bleeding\Test-Trial.ps1 -Luau '<path to luau.exe>'`. This exercises the ledger plus both assembled builds against a simulated host. Tests include verified readback, stale actor, intervening armor or HP, refused writes, protected intervals, pause, clock gaps, lethal ties and no pending loss after death. The food, armor and fall examples from [the selected observations](../memory/trials.csv) replay observed deltas at their relative times with synthetic ticks between them. The armor example shifts all events 25 ms to make room for a baseline.

## In game, no writes

Build with `.\bleeding\Build-Trial.ps1`. The builder emits a temporary file path. Copy only that file to the active `bin/scripts` directory when the protagonist is already in ordinary play. The observation build excludes the setter entirely. Never copy the source directory into a watched folder. Check `bin/vise.log` for `ACE17 observe`. Remove the trial file after the run. Use a clean run for each condition.

Left-arm weight 0.10 and right-leg weight 0.05 yield 1.25 HP/s. At the first sample reaching 12 active seconds a simulated arm tourniquet changes this to 0.416667. At 24 seconds both resume. The last sample at or after 36 seconds stops the trial. The ledger settles the prior rate on the change frame. At exact boundaries expect 15, 5 and 15 whole points. Frame timing may leave a fraction or change the last whole point. The live HP baseline never includes the hypothetical loss. Use the separate mock to replay a draining patient.

- `g` is game ms. `active` excludes unreliable intervals. `hp` and `armor` are observed values. `dh` and `da` compare with the prior valid sample or confirmed readback. `possible` is an unexplained HP drop, subject to [independent hit evidence](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7998129558). Neither an armor decrease nor a hypothetical debit creates a hit.
- `rate` applies through this observation. `next` applies afterward. `due` is whole HP. `carry` retains unsettled loss. `afterHP` and `afterArmor` are from immediate readback when available. An ambiguous interval stops the run without repair, retry or reclassification. A verified readback cannot exclude simultaneous changes that cancel out.
- Fade, switch, missing signal, changed actor, model or UI generation and backwards clock end the run or invalidate the baseline. A stalled game clock, gap over 500 ms, cutscene signal or disabled damage holds the ledger. A mission label alone does not freeze observation. The VISE prompt helper uses `IS_PLAYER_CONTROL_ON` for interaction validity. It is unsuitable as a general control check. Actual scripted health ownership, invulnerability and menu transitions still need independent validation.

## One-point comparison with the player present

Use disposable progress, free play and an independent observer. Run the matching no-write control first. LMB reserves F10 for its menu. Check F7 is free or use the blind V3 probe, which leaves it free. Build separately with `.\bleeding\Build-Trial.ps1 -OnePoint`. The filename is shared by the two builds. Verify `ACE17 one-point ready / F7 twice` before tapping **F7 twice within three seconds** while stationary in a safe place. One tap expires without arming. The build times out after 90 seconds. Unload it after the run.

Only the first due debit is eligible, with a floor of 101 HP remaining. Mission, protection, timing gap or unreliable reads stop the attempt. The adapter requests exactly one point with invincibility respected. Verify the immediate result and compare independent HUD feedback, armor and recovery against the control. The probe does not grant armor, simulate food or provoke impacts. Record any nearby genuine changes before and after the debit separately. Avoid interpreting another sampler's HP drop as a second injury.

Any observed change in HP or armor between arming and the first debit cancels the trial. Wait for stable readings before starting a new run.

Do not infer repeated-write safety or lethal behavior from this trial. Review one point with and without armor before designing repeated or lethal runs. Real death requires a separate player-ready test. Keep the full log local.

## What restores the missing HP?

Two one-point trials showed a gain 570 ms after the observed loss. The independent probe sampled whole HP on each tick. Its counts differed by 21 and 20 ticks respectively. Either a gradual gain or an instant correction could look like 179 → 180.

Run `Test-Trial.ps1` first. The recovery mock exercises steps, a single jump, flat HP, changed conditions, a refused write and interruptions. For a live run, use the same offline setup and disposable progress as above. Remove any previous writer. Copy only [recovery.luau](recovery.luau) to `bin/scripts/ace_bleeding_trial.luau` and check for `ACE17 recovery ready`. This separate script can deduct **four real HP once**. It leaves recharge settings untouched. It never retries or restores HP. Remove the file after the attempt or timeout.

1. Start at 180 HP and 150 armor in free play. Tap F7 twice within three seconds, within 180 seconds of loading. Stand still for 35 seconds without food, other actions, menus or focus changes.
2. The script requires three seconds of stable readings before requesting 176 HP. It checks immediate readback and then observes for 30 game seconds. Stop interpreting a run if health or armor changes during the control, the character changes, a clock stalls or skips over 150 ms, or there is any outside interference.
3. Compare the write and transitions with the separate hit probe. Each time interval starts after the previous sample and ends at the first observation of the new HP, measured from verified readback in both game and elapsed milliseconds. The first and last samples bound the observed change. The game may hold fractional HP internally.
4. Intermediate values support incremental recovery. A jump straight to 180 is consistent with a correction or a fast heal within one sampling interval. No gain within 30 seconds would prompt a check for a health threshold or changed conditions. This experiment alone cannot identify the code responsible.

The first live run used 12 seconds. Its last sample at 12.023 s showed 179 HP. The independent observer recorded gains at 2.236, 9.465, 11.645 and 12.156 s after the loss, reaching the measured maximum of 180 HP. Armor stayed at 150. The revised 30-second window covers that late gain in a synthetic replay on a 25 ms clock. It still needs a live repeat.
