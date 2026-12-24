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

Use disposable progress, free play and an independent observer. Run the matching no-write control first. Check whether Ctrl + F10 conflicts with the local profile. Build separately with `.\bleeding\Build-Trial.ps1 -OnePoint`. The filename is shared by the two builds. Verify `ACE17 one-point ready` before pressing **Ctrl + F10** once while stationary in a safe place. The build times out after 90 seconds. Unload it after the run.

Only the first due debit is eligible, with a floor of 101 HP remaining. Mission, protection, timing gap or unreliable reads stop the attempt. The adapter requests exactly one point with invincibility respected. Verify the immediate result and compare independent HUD feedback, armor and recovery against the control. The probe does not grant armor, simulate food or provoke impacts. Record any nearby genuine changes before and after the debit separately. Avoid interpreting another sampler's HP drop as a second injury.

Do not infer repeated-write safety or lethal behavior from this trial. Review one point with and without armor before designing repeated or lethal runs. Real death requires a separate player-ready test. Keep the full log local.
