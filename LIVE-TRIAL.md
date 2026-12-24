# Field care · disposable VISE trial

[Can LMB run the body map and safely return control to gameplay?](https://github.com/VyMajoris/gta-ace-medical/issues/20) tests [the approved body map](https://github.com/VyMajoris/gta-ace-medical/issues/11#issuecomment-8006335205). One script and one texture simulate a single patient. The script reads the game and uses VISE's focused UI kit for drawing and temporary control capture. The trial’s injuries, HP, supplies, medication and clock exist only in memory. The actual story world can still hurt the player.

## Try it

Use offline story mode with LMB 0.8.1, VISE 0.9.8 and game build 1.0.2.1. Copy [ace_body_regions.png](ace_body_regions.png), then [ace_body_map_trial.luau](ace_body_map_trial.luau) into the active installation’s `bin/scripts` alongside the bundled `lib` directory. Leave the other scripts and settings intact. With Luau watch on, resume briefly and look for `ACE20 v4 ready` and `tick ready` in `bin/vise.log`. Otherwise start with the files in place. To retire the trial, close the screen and move only these two files out of the scripts directory. Check for the unload message or exit LMB before removing them.

The first 4K trial showed gaps between rotated limb segments. Version 2 uses the six original vector paths from [the selected browser design](https://github.com/VyMajoris/gta-ace-medical/blob/948bf6b7f87ace08a0fd8b1e76c3236b1f46d4fb/medical-screen-prototype.html) as separate tinted regions in one texture. Look for `anatomy=true` on the first draw. If the texture fails to load, the screen falls back to a compact diagram. Confirm the actual image and left/right orientation with the player.

Start stationary, unarmed, on foot, away from traffic. The first press of **K** opens the simulation. K also closes it. If the screen is invisible, press K once more and check the log before trying any actions. Do not use this prototype for ordinary play.

| Action | Keyboard | Controller trial |
| --- | --- | --- |
| Open or close | K | LB + D-pad down |
| Select body region | W / S | D-pad left / right |
| Choose category | Q / E | LB / RB |
| Choose item or warning response | Up / Down | D-pad up / down |
| Use selected item | Enter | A |
| Back or cancel | Backspace | B |
| History | H | Y |
| Alternate between fresh cases while idle | F6 | X |

The local LMB profile maps M to View and Esc to Menu. This trial uses K and Backspace to avoid those collisions. Change `KEY`, `PAD` or `BACK` in the script before loading to try other bindings. The controller chord avoids the kit's LB + RB Mods shortcut. Leave the bundled help example inactive because it shares the trial chord. Confirm the chord does not launch a normal game action. Release both buttons after opening.

## Record one observation at a time

1. **Focus.** Confirm that the front view shows your left arm on the viewer's right and your right leg opposite. Check selection with S then W. Check for foot movement, camera change, combat, unwanted phone or wheel, and extra item use. Close with K. Confirm ordinary movement returns. Only try held input from a safe stationary position. Report leakage before continuing.
2. **Care.** Start a field dressing on the left arm. Cancel before 12 seconds and check for a single refund to four. Start again, open history briefly and return. Check for three remaining, a bandaged arm and a bleeding leg. The starting rate of 1.25 simulated HP/s falls to about 0.42. A healthy region explains why a dressing is unavailable.
3. **Delay.** From the original case use F6 once. The new arm has a tourniquet. Press Q for medication and Enter for morphine. Enter again should choose Back with no cost. Open the warning again, select Confirm with Up and accept. After five active seconds check for one item left and a delayed effect. Try a repeat and back out. Q from medication, Down and Enter remove the tourniquet in seven seconds. Check the return to two tourniquets, resumed bleeding and pain relief building over the next 30 seconds.
4. **Time.** Compare normal play with history open, an actual pause and resume, a frame stall and a competing menu separately. Note action time remaining, HP, supply changes and input release. Watch for a failed close, catch-up or a duplicate refund. Try a panel reset between cases.
5. **Boundaries.** Compare normal mission play, loss of focus, scripted protection, cutscene, switch, death, reload and script unload separately as opportunities arise on disposable progress. Do not trigger irreversible story changes for a trial. Note whether a character change starts a fresh fixture. Record physical controller trials separately from keyboard. At 16:9 and ultrawide, check labels, orientation and clipping. Mouse clicks do not select or use an item in this version. The SDK exposes button state without a verified cursor position. Defer pointer targeting at both resolutions.

## Interpreting evidence

Version 4 checks whether another kit screen took focus before completing an action. To reproduce the boundary offline, begin a 12-second field dressing. With 475 ms remaining, deliver a competing `vise.ui_kit.focus` event with a different owner, then step the game clock by 500 ms. V3 completed the dressing before the kit closed it. V4 should close, refund once, leave the arm open and account for the same 500 ms of bleeding. Repeat with a direct cancel. A Back press inside history dismisses history first. An ordinary pause should freeze the action without refunding. A simulated event cannot establish how a particular GTA menu signals focus loss.

Filter the local log for `ACE20` and `ui_kit`. The former records game milliseconds (`g`), accumulated simulated seconds (`t`), simulated HP, selected region, category and row. Region order is head, torso, left arm, right arm, left leg, right leg. Look for opening resolution, backend, sprite peak, action starts, refunds, spending, delay, release, clock gaps and close reason. A log line saying input was released only means the script stopped its guard. Confirm actual control by playing. Share short sanitized observations, never full logs or saves.

This is a trial of the interface. Only two fixture wounds are present. Time starts on first open and continues with the screen closed. A zero timer step or a sample gap over 500 ms skips advancement. A detected fade, missing actor, death, actor/model change, backwards clock or game UI generation change discards the fixture. This conservative reset can lose simulated state on a fade. These signals do not identify every pause, reload, protected interval or focus loss. A new observed HP decrease conservatively interrupts care. Elapsed time comes from the game clock, independent of the UI animation delta. No simulated effects are applied to actual movement, aim or health. Reopenings and per-item stock are for exercising the screen. Do not use this trial to certify balance or persistence.
