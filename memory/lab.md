# Lab notes

[Current position](README.md) · [Design route](route.md)

## Recover the sources from a fresh clone

The early investigations live in separate Git branches and were developed in sibling worktrees. An old worktree can contain an older glossary. Use the current main branch for [project language](../CONTEXT.md) and [instructions](../AGENTS.md). Avoid copying those branches wholesale onto main.

| When you need | Branch | Pinned source |
| --- | --- | --- |
| Hit sampling, flags and candidate locations | `research/signals` | [Hit signals](https://github.com/VyMajoris/gta-ace-medical/blob/b6eeba3d243eef4e9fe5008fbea981bfbd6688ee/research/hit-signals.md) |
| ACE3 wound types, treatment tables, coverage and timing | `research/rules` | [Wound rules](https://github.com/VyMajoris/gta-ace-medical/blob/63293c4ae55089429b40f0e0d8f4b2c423142063/research/ace-wound-rules.md) |
| Layout, focus, controller and mouse limitations | `research/interface` | [Medical interface](https://github.com/VyMajoris/gta-ace-medical/blob/b4d5a63cff893f6f445ed70bbd401c0f43088528/research/medical-interface.md) |
| External storage, save bridge, identity and rollback | `research/storage` | [Save identity](https://github.com/VyMajoris/gta-ace-medical/blob/695e8ad4fccf9c34d64e568f0ee228d83d287750/research/save-identity.md) |
| Rollback and protagonist markers | `prototype/save-identity` | [Walkthrough](https://github.com/VyMajoris/gta-ace-medical/blob/78b2f4ab8dd8b1625a8e4c9bbf19fe3994fa0dcc/prototype/save-identity/walkthrough.html) · [Trial guide](https://github.com/VyMajoris/gta-ace-medical/blob/78b2f4ab8dd8b1625a8e4c9bbf19fe3994fa0dcc/prototype/save-identity/README.md) · [Token probe](https://github.com/VyMajoris/gta-ace-medical/blob/78b2f4ab8dd8b1625a8e4c9bbf19fe3994fa0dcc/prototype/save-identity/ace_save_probe.luau) |
| Original sampling and the later motion upgrade | `prototype/hit-detection` | [First probe](https://github.com/VyMajoris/gta-ace-medical/tree/a2fec428911be590e3756522373a00fa58a43f7c) · [Motion probe, HUD and reviewer](https://github.com/VyMajoris/gta-ace-medical/tree/bf294fce100b1bc831d30cc015d136021400e0a2) |
| Independent limb observations | `prototype/limb-validation` | [Blind protocol](https://github.com/VyMajoris/gta-ace-medical/blob/b1a856cb8f08d57e7ce0fbc0ce701a050e3e8f53/README.md) · [Local reviewer](https://github.com/VyMajoris/gta-ace-medical/blob/b1a856cb8f08d57e7ce0fbc0ce701a050e3e8f53/Blind.html) |
| Bleeding and HP attribution | `prototype/bleeding` | [Protocol and tests](https://github.com/VyMajoris/gta-ace-medical/blob/21ffcc7735d4bb13c5fc71b031a19c3e2d6e5d76/bleeding/README.md) |
| Selected body map and two alternatives | `prototype/medical-screen` | [Standalone HTML](https://github.com/VyMajoris/gta-ace-medical/blob/948bf6b7f87ace08a0fd8b1e76c3236b1f46d4fb/medical-screen-prototype.html) · [Playtest guide](https://github.com/VyMajoris/gta-ace-medical/blob/948bf6b7f87ace08a0fd8b1e76c3236b1f46d4fb/PLAYTEST.md) |
| Live body map with simulated treatment | `prototype/live-body-map` | [VISE script](https://github.com/VyMajoris/gta-ace-medical/blob/c9fdaddfa1691c690910217eafc48617dc2a8c85/ace_body_map_trial.luau) · [Anatomy texture](https://github.com/VyMajoris/gta-ace-medical/blob/c9fdaddfa1691c690910217eafc48617dc2a8c85/ace_body_regions.png) · [Trial guide](https://github.com/VyMajoris/gta-ace-medical/blob/c9fdaddfa1691c690910217eafc48617dc2a8c85/LIVE-TRIAL.md) |
| Kit, treatment times and choosing speed | `claude/peaceful-chaum-0dfa10` | [Timed replay](https://github.com/VyMajoris/gta-ace-medical/blob/1e7de0a7ac2e45a49485ef8df3a44f7caeb9834b/prototype/kit-pacing/kit-pacing.html) · [Guide and results](https://github.com/VyMajoris/gta-ace-medical/blob/1e7de0a7ac2e45a49485ef8df3a44f7caeb9834b/prototype/kit-pacing/README.md) |

The branch notes contain recommendations made **before** owner decisions. Use the corresponding resolution comments on the [map](https://github.com/VyMajoris/gta-ace-medical/issues/1) for the selected behavior. Some clones fetch only main. Inspect without switching branches, for example from the repository root with origin pointing at this project.

```sh
git remote -v
git worktree list
git fetch origin research/interface
git show FETCH_HEAD:research/medical-interface.md
git fetch origin prototype/hit-detection
git show FETCH_HEAD:README.md
```

With authenticated GitHub CLI access, check current work and blockers. Substitute the relevant issue number in the last command.

```sh
gh api --paginate repos/VyMajoris/gta-ace-medical/issues/1/sub_issues --jq '.[] | select(.state=="open") | [.title,.issue_dependencies_summary.blocked_by,[.assignees[].login],.html_url]'
gh api --paginate repos/VyMajoris/gta-ace-medical/issues/11/dependencies/blocked_by --jq '.[] | [.state,.title]'
```

## Replay the desktop screen

Download the standalone HTML above or locate the prototype branch with `git worktree list`. Open the file in a browser. A is selected by default. Left and right arrows preserve patient state across layouts. Reset restores a case. The paused start, time jumps and hidden-tab pause are simulation aids. The 220 HP ceiling is an example.

In Chrome, a completed field dressing left three available and the leg bleeding at about 0.42 HP/s. In the delayed medication case, Back had initial focus. Selecting Confirm and closing with M before completion returned the item, leaving two available. Physical gamepad input, VISE focus and live timing need [the LMB trial](https://github.com/VyMajoris/gta-ace-medical/issues/20).

## Resume the live body map

Use the V5 script and matching texture together under `bin/scripts`. The hit probe is independent. Close the screen before replacing files. After a reload, check the version, first tick, open event and actual image separately. A running sampler alone does not establish that the panel opened.

The trial uses K and Backspace because M and Esc also trigger View and Menu here. LB + D-pad down overlaps the bundled help example, which was inactive. The SDK exposes mouse buttons without verified pointer coordinates. Direct selection is disabled. The kit's game renderer budgets 360 sprites. V1 showed gaps despite zero dropped pieces at a peak of 334. V2 uses six tinted regions from the approved diagram. Check actual control restoration with the player. A kit focus change, a clock gap and a true pause are different observations. The prototype skips gaps over 500 ms and discards the fixture on a detected fade or actor change.

V2 drew 323 pieces on opening and peaked at 339 during the two-dressing trial. The owner’s screenshots confirmed connected limbs. Its “spent x3” means one used and three remaining. The [V3 wording change](https://github.com/VyMajoris/gta-ace-medical/blob/546f9d07c9ae31872e2cfcf008197816fe9a227b/LIVE-TRIAL.md) explicitly distinguishes use and remaining stock. VISE loaded V3 after the V2 panel closed. The installed files matched the branch. A pad-labelled Back preceded input release by 158 game ms. Movement crossed the probe threshold 746 ms after release. This does not rule out held-button leakage or prove physical device identity.

[The V4 trial](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8015527261) confirmed the keyboard refund in History at 4K. History kept draining simulated HP. At 9 HP, restarting a 12-second dressing ran out of time and returned the item once at zero. Exit History before resetting. F6 alternates fresh cases with and without an arm tourniquet. A brief speed increase while open needs player context. In a separate live pause trial the dressing took 12.000 active seconds across three skipped gaps (12.286, 16.018 and 2.018 s). The trace cannot distinguish manual pauses from other gaps. Simulated HP fell from 155 to 140, exactly 15 lost. The arm used one dressing. Three remained and the leg kept bleeding at 0.417 HP/s.

Two E presses from Dressings reached Morphine. The first warning opened on Back. Up selected Confirm before the owner's screenshot. One dose took five seconds and stayed delayed until the case ended at zero HP. Automated key taps were unreliable. Do not treat missing events as proof of a binding conflict.

[The V5 live replay](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8016155716) drove menu actions on the game clock. The repeat warning showed Back, suppression and delayed medication together. Removing the tourniquet returned stock to two, released one dose and restored 1.25 HP/s. Active relief passed 32 seconds later. History and a synthetic focus handoff passed. An actual hot reload during treatment refunded once before discard. Restore the manual file after either generated build. [Repeat with the local kit or in LMB](https://github.com/VyMajoris/gta-ace-medical/blob/c9fdaddfa1691c690910217eafc48617dc2a8c85/LIVE-TRIAL.md#reproduce-the-v5-checks). Never count simulated events as physical input or a real scene change.

V4 settles care after checking competing kit focus and direct cancellation. With 475 ms left and a 500 ms frame, an offline replay of V3 spent the item. V4 refunded it once and retained the bleeding cost. Simulated controller navigation, held-key release, stalls and resets passed with the bundled kit. Test host signals in LMB independently.

## Save identity experiment

[Review and offline results](https://github.com/VyMajoris/gta-ace-medical/issues/13#issuecomment-8033252147) — The original and revised probes each passed 16 simulated scenarios. Five browser walkthroughs ran. Two snapshots can share a protagonist, clock and bank balance but contain different kits. The demo assumes a detected load. The live probe can miss one, so record detection separately from the player's choice. The proposed hold on spending and bleeding awaits owner review.

The probe uses isolated VISE storage. Keep story-save payload calls out of the trial. The [V1 guide](https://github.com/VyMajoris/gta-ace-medical/blob/021df0196fc32836b9b73637686898252ccfed8b/prototype/save-identity/README.md) includes the live bindings. F3 runs a separate animation test. F2 selects a step, F7 spends or cycles, F4 marks or confirms, and End toggles display. Keep the bleeding writer unloaded. All 16 mock cases passed with the revised keys. The panel and log confirmed Lucia and J4/L4 with the counter and bank signal available. After two unlabelled submissions, the owner selected `save-A` with F2 and manually saved. Snapshot 3 was recorded automatically with J4/L4. Three more unlabelled submissions preceded two Lucia spends. The log showed J4/L3 then J4/L2, matching the previous and current external records. Save A remained J4/L4. The second manual save was recorded as snapshot 7 labelled save-B at J4/L2. Unlabelled snapshot 8 shared the same character, balance and tokens 23 game seconds later. Snapshot numbers do not identify GTA slots. Check the 24-entry rolling history before loading. The owner cannot switch to Jason yet.

The owner loaded A as Lucia without pressing probe keys. VISE logged `load-pending` and a 7,148 game-second rollback. The first settled sample matched only snapshot 3 (+59 game seconds). After a second fade both 3 (+143) and 4 (−152) fit the ±180-second window. Both carry J4/L4. The probe held new submissions and blocked spending, leaving J4/L2 intact. The owner confirmed snapshot 3. The verdict recorded six held submissions and an ambiguous guess. The HUD returned to TRUSTED and isolated storage confirmed J4/L4. F4 also opened the VISE mod menu. Avoid this binding in the next build.

On the owner's B load, the final `load-pending` preceded a +2,589 game-second jump. Both settled samples returned `ambiguous-3`. Snapshots 7 (save-B) and 8 held J4/L2. Snapshot 22 held J4/L4 and was closest to the second sample (82 seconds versus 136 and 159). Both newest and closest would have restored two extra tokens. Spending stayed blocked at J4/L4 pending confirmation. The log confirmed manual selection of 7 with one held submission. The HUD and probe storage agreed on TRUSTED and J4/L2.

After record 29 the owner spent one Lucia token and restarted the game. The new process logged `record=found`, `DOUBT start` and J4/L1 with 24 snapshots. The owner's manual B load triggered `load-pending` and a 1,722 game-second rollback. Both settled readings again matched 7, 8 and 22. The probe kept J4/L1 until the owner selected snapshot 7. The verdict logged `picked=#7:save-B`, `ambiguous-3`, `kit=J4/L2` and `held=4`. The HUD returned to TRUSTED. Manual restart restoration passed.

Marker retention failed. Committing held records 30–33 pushed 7 out of the 24-entry history at 31. After record 34, current storage held 11–34 and the previous copy held 10–33. Both retained J4/L2 and neither contained 7 or the save-B label. Matching token counts cannot identify B. This concerns only the probe's history. A proposed follow-up is to retain labelled snapshots separately and retest past 24 unlabelled submissions.

**New lead from replaying the same restart log.** VISE logged a title read of `SARC0015` before script startup, a duplicate marked same load, then `SARC0007` between load-pending and the owner's B result. The [slot list](https://github.com/letilav0/VISE/blob/v0.9.8/docs/re/save-slots.md#L8-L11) identifies the first as autosave. The second is a manual slot. Its number matching probe snapshot 7 is coincidental. Filter for title reads, since unrelated writes can mention other containers. [VISE logs accepted reads](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/save_blob.cpp#L512-L534) before async completion. This single trace cannot prove which revision finished loading. The V1 Luau probe lacks that signal. [LMB commits a version by directory rename](https://github.com/larp-more-better/larp-more-better/blob/v0.8.1/crates/larp-hle/src/modules/xgamesave.rs#L1-L18). A staging rename can represent a new revision.

**[V2 observer](https://github.com/VyMajoris/gta-ace-medical/tree/021df0196fc32836b9b73637686898252ccfed8b/prototype/save-identity/v2).** The external Python process reads VISE log events and committed directory metadata. Snapshot keys use directory identity and revision metadata. A live run indexed eight manual slots and one autosave. The owner's verified B choice seeded SARC0007 v1 at J4/L2. Six V1 submissions paired with autosave versions 506–511 within the provisional four-second window. All seven snapshots remained in the external JSON. V2 never changes the V1 HUD. Only its own trace rolls over.

**Scratch runs.** Replaying the captured B sequence restored J4/L2 from a simulated J4/L1 before any V1 verdict. A separate run retained B through 30 autosaves and followed an intact same-volume rename. Unknown copies and unpaired overwrites stayed on hold. Five guided browser runs completed.

**Missed live window.** The 15-minute observer stopped at V1 event 67. The owner spent one Lucia token after event 99 and loaded B. VISE logged J4/L1, a read of SARC0007 and two settled samples without a verdict. The observer cursor was still before the spend. Both JSON copies already showed J4/L2. Replaying those actual events as incoming data against scratch storage produced J4/L1 then J4/L2 on disk. The original stayed unchanged. A matching final count alone cannot pass this trial. Verify an active watcher and its event history before and after the reload. If V1 is in DOUBT, F7 cycles choices instead of spending. A clean clone has no personal baseline, so follow the guide to bind a known choice.

**[Game session observer](https://github.com/VyMajoris/gta-ace-medical/tree/4656651d7c79ae34c0f51c1b2b995ada3316b485/prototype/save-identity/v2).** The default follows one running game in the selected installation until its process exits. Use `--once` for a historical scan. Restart the observer after relaunching LMB. Verified the exit path with a short-lived stand-in process. In the repeat, historical catch-up put J4/L1 on disk with status hold. B still had J4/L2. Two fresh autosave changes left the hold intact. The owner reloaded B and waited without probe input. The observer saw a fresh title read of SARC0007, matched v1 at the first settled Lucia sample and logged J4/L1 → J4/L2. The JSON confirmed a settled nonhistorical match and no manual choice. V1 still held J4/L1 and reported no guess. Live restoration passed for this previously bound revision. Keep the two kits distinct when interpreting the HUD. Validate a fresh manual commit separately.

## Bleeding controls

[Two no-write controls](https://github.com/VyMajoris/gta-ace-medical/issues/17#issuecomment-8016636584) each calculated 15 + 5 + 15 HP over 36 active seconds in LMB, once overlapping the V5 menu. The patients were independent. The temporary observer was removed. The default builder excludes the setter. Use the one-point variant only with the player present on disposable progress. Do not infer successful writes, protection coverage or death behavior from a mock. The bundled prompt helper uses IS_PLAYER_CONTROL_ON for interaction validity. Do not use its name as proof of player control.

The first unarmored setup saw 130 → 110 → 90 HP before installation. No test deduction occurred. The [protocol](https://github.com/VyMajoris/gta-ace-medical/blob/21ffcc7735d4bb13c5fc71b031a19c3e2d6e5d76/bleeding/README.md) uses two F7 taps within three seconds because LMB reserves F10. Build fresh with `-OnePoint` and check for the F7 readiness message. The mock verifies that a single tap, late second tap or intervening HP or armor change prevents a write.

[One-point trials and recovery trace](https://github.com/VyMajoris/gta-ace-medical/issues/17#issuecomment-8032741325) — After the player ate, the independent probe saw 90 → 123 → 130 → 180 HP. The two one-point builds required 180 HP and either zero or 150 armor. A separate stock vest helper supplied the latter. The armored build allowed 180 seconds to trigger, compared with the standard 90 seconds. The 1.25 HP/s trials each verified one point on the first attempt, leaving 0.25250 and 0.27125 HP unsettled respectively. Both observed 180 → 179 → 180 with armor unchanged and no fresh bone. These losses came from the script. All temporary writers were removed.

The 570 ms readings spanned 21 and 20 ticks. The helper makes one setter call and has no recovery timer. For the four-point trial the player confirmed 20 uninterrupted seconds. After a 3,009 ms control, the probe verified 180 → 176 at 150 armor. Game-time brackets for 177, 178 and 179 HP were (2205,2236], (9439,9465] and (11617,11646] ms. The independent observer recorded all four gains at 2,236, 9,465, 11,645 and 12,156 elapsed ms. The final gain reached the measured maximum of 180 HP, 511 ms after reaching 179. Armor held at 150.

The first recovery script stopped sampling at 12.023 s and missed the final gain. The [updated probe](https://github.com/VyMajoris/gta-ace-medical/blob/21ffcc7735d4bb13c5fc71b031a19c3e2d6e5d76/bleeding/recovery.luau) observes for 30 seconds. The extended window passed a [synthetic replay](https://github.com/VyMajoris/gta-ace-medical/blob/21ffcc7735d4bb13c5fc71b031a19c3e2d6e5d76/bleeding/recovery-mock.luau) and still needs live validation. Recovery source, repeated loss, feedback, overlapping hits, protected intervals and lethal behavior remain open.

## Repeat a live observation

Use [V3 for the blind comparison](https://github.com/VyMajoris/gta-ace-medical/issues/16#issuecomment-8016411029). The game showed the F8 sprite prompt even when the normal HUD callback did not fire. One F8 begins recording and the next ends that attempt. Leave a second of margin. Keep the protagonist’s observed side separate from the predicted tag. Only use the matching blind viewer. The scripted idle drill and mock frames verify plumbing alone. V3 ignores F7.

### Prior V2 motion workflow

**Baseline checked 2026-12-23** — Windows x64, offline story mode, LMB 0.8.1, VISE 0.9.8, title 1.0.2.1. Check the local LMB install’s `bin/BUILD.txt`, `bin/vise-bundle.json` and matching native profile before assuming the same behavior on another installation. Find the active install rather than depending on a drive letter.

1. With the owner ready for a live trial, follow the [probe play guide](https://github.com/VyMajoris/gta-ace-medical/blob/bf294fce100b1bc831d30cc015d136021400e0a2/README.md). V2 and V3 share the same filename. Check the installed version and preserve the desired branch before switching. The read-only script cannot protect story progress from normal gameplay.
2. Resume gameplay briefly after a hot reload. Look in `bin/vise.log` for `ACE-START v2` and `ACE1` records with a `P2` suffix section. Version 2 still uses the ACE1 prefix. `ACE-READ` identifies a failed read. A visible panel is a separate check from a running sampler.
3. If drawing fails, the Windows Python/Tk helper `Live HUD.pyw` follows that log beside the running LMB executable. It looks for the game window and needs restarting after the game restarts. Frame generation can interfere with the built-in overlay. Verify logging before changing any graphics settings.
4. Leave the case on Free or press F7 to label the intended trial. F8 marks without starting or stopping capture. Mark before the event and again once settled. An after-only marker can still locate earlier rows. F9 toggles display. Ask the player what happened independently. Log labels and intended targets are not ground truth.
5. Open `Review.html` locally, select the log and re-open it to refresh. Its initial examples are synthetic. Keep notes before refreshing. Examine both sides of the marker. Compare segment, HP, armor, tag age, motion and the next tick. The log can include several probe runs and labels restart. A missing sample, identity switch or new segment breaks continuity.
6. Preserve only the necessary sanitized comparison. Keep game logs, unrelated console output, save files and the game install outside Git. Move the probe out of the watched scripts folder to end sampling when requested.

**Armor trial exception.** The player could not obtain armor during testing. A separate, one-time outfit helper equipped the stock vest. Its verification recorded 150 armor and 220 HP. This changed the character for that test. The hit probe itself never grants armor. The helper is outside the shared probe and should not be run when reproducing read-only measurements.

**Original workspace only.** In the original multi-folder workspace, `work/gta-ace-medical` holds main. Its siblings `medical-hit-prototype`, `medical-interface`, `medical-signals`, `medical-rules` and `medical-storage` correspond to the branches above. Local tools included Luau 0.751 for offline checks and Python with Tk for the fallback HUD. The former `outputs/pain-and-medication-draft.md` review copy was superseded by the published decision. A new clone needs none of the original scratch folders.

## Reading the trial data

[trials.csv](trials.csv) is a curated, de-identified extract of local VISE probe observations from the baseline session. It keeps 102 selected rows from 13 independent windows. The first 11 windows include all 37 HP-loss readings in the published comparison. The two unlabelled windows are additional observations. They are excluded from the labeled totals. The CSV is for comparison and test inputs. It omits ticks and cannot be imported as a raw VISE log.

- `trial` is a human label. `probe` distinguishes original and motion captures. Every window starts at its own first selected row at `elapsed_ms=0`. Order is local to that window. Deltas refer to the preceding sampled tick, which may be omitted. Reconstruct pre-loss HP as `hp - delta_hp`.
- `bone_status` and `bone_age_ms` describe the last tag transition. −1 means no observed transition. `candidate` is the tentative region and skeleton name. A missing mapping stays unknown. The raw buffer contains a possible lowercase name hash in the low four bytes. The script checks a corresponding bone index. A valid index cannot date an impact.
- Read `flags` as five **text** characters in order — damaged by ped, damaged by vehicle, melee state, falling, in vehicle. `motion` is vehicle contact, player contact, airborne, ragdoll, landing. Preserve leading zeroes. A question mark means unavailable or inapplicable. Empty motion fields on the first probe mean the sensor was absent. `cue` is a diagnostic hint. Speeds are meters per second. Negative vertical speed is downward.

| Window | What to check against the player’s report |
| --- | --- |
| [gunfire, punches, vehicle_exit, truck](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7996533716) | Two gunfire losses can be 27 ms apart. The truck’s hand tag leads damage by 70 ms. Exiting a moving car starts a different sequence. The player confirmed the truck’s side only. |
| [scrape](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7996968909), [head_on](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997072629), [ejection](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997149834) | Compare the tick after the loss. The 60 HP seated impact and the later 1 HP loss straddle a change of occupancy. The earlier [wall run with zero loss](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7996610766) had no speed measurement and is outside this extract. |
| [fatal_fall](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997279151), [survived_fall](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997409564) | The shorter fall had faster observed descent and no usable bone. The fatal sample ended at zero. Neither gives a universal height threshold. |
| [food](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997565883), [armor](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997952667) | The two gains were 5,032 ms apart after one item. Five armor decreases happened before the first marker. A later HP loss cannot establish same-shot overflow. |
| unlabelled_gains_a, unlabelled_gains_b | One sequence recovers from 77 to 85 in eight one-point gains. Another rises from 69 to 80. Their causes are unknown. Use them to challenge an assumption of steady decay. Neither establishes a regeneration cap. |

To check the extract without a game, load it as CSV. Excluding trials starting with `unlabelled_`, select `event=loss`. Count unknown candidates first. Of 37 readings, 8 are unknown, 19 mapped tags changed and 10 mapped tags stayed the same. Those are signal counts, not confirmed regions.

## Traps for later prototypes

- **Save ownership.** External VISE data can survive across unrelated playthroughs. A generation change can signal a load without identifying the slot. Even reading a named payload with the story bridge can register it for subsequent changes. Until the owner decides the container policy, use isolated external markers on disposable progress. See [the save investigation](https://github.com/VyMajoris/gta-ace-medical/blob/695e8ad4fccf9c34d64e568f0ee228d83d287750/research/save-identity.md).
- **Input and time.** A focused VISE screen can block gameplay controls without pausing the world. UI frame deltas can be clamped. Keep action time, bleeding and medication on the same active clock. Check for weapon input on close and lost focus during treatment.
- **Modifiers.** The local VISE UI kit lists sprint among blocked controls. That is a lead for a test. Shot spread or camera shake alone cannot demonstrate reversible aim sway. Check release on switch, reload and vehicle entry. A simulated HUD or replay cannot verify a native effect.
- **Attribution.** A setter returning success cannot show whether a debit took effect, changed armor or hid an independent hit. The read-only probe never established any of these outcomes. Keep gameplay observations separate from simulations and proposed acceptance tests.
