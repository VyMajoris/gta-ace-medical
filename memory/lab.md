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
| Original sampling and the later motion upgrade | `prototype/hit-detection` | [First probe](https://github.com/VyMajoris/gta-ace-medical/tree/a2fec428911be590e3756522373a00fa58a43f7c) · [Motion probe, HUD and reviewer](https://github.com/VyMajoris/gta-ace-medical/tree/bf294fce100b1bc831d30cc015d136021400e0a2) |
| Independent limb observations | `prototype/limb-validation` | [Blind protocol](https://github.com/VyMajoris/gta-ace-medical/blob/b1a856cb8f08d57e7ce0fbc0ce701a050e3e8f53/README.md) · [Local reviewer](https://github.com/VyMajoris/gta-ace-medical/blob/b1a856cb8f08d57e7ce0fbc0ce701a050e3e8f53/Blind.html) |
| Bleeding and HP attribution | `prototype/bleeding` | [Protocol and tests](https://github.com/VyMajoris/gta-ace-medical/blob/be884aad5ee907ab984232046b5b0552c6f61490/bleeding/README.md) |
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

## Bleeding controls

[Two no-write controls](https://github.com/VyMajoris/gta-ace-medical/issues/17#issuecomment-8016636584) each calculated 15 + 5 + 15 HP over 36 active seconds in LMB, once overlapping the V5 menu. The patients were independent. The temporary observer was removed. The default builder excludes the setter. Use the one-point variant only with the player present on disposable progress. Do not infer successful writes, protection coverage or death behavior from a mock. The bundled prompt helper uses IS_PLAYER_CONTROL_ON for interaction validity. Do not use its name as proof of player control.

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
- **Custom item models.** VISE 0.9.8 can load our own props from loose files. The [converter guide](https://github.com/letilav0/VISE/blob/v0.9.8/docs/custom-props.md) needs a small stock prop extracted with OpenRAGE 0.9.0. It copies that prop’s bounds into the archetype, so a larger model could be culled while in view. The [tourniquet prototype](../prototype/medical-props/README.md) rewrites them. An F11 test loaded it in the game, attached it to the left upper arm and removed it. The hand attachment and the owner’s view of its fit are still open. Keep donor and converted files out of the repository because they contain game data.
- **Custom animations.** VISE 0.9.8 can play our own `.zcd` clips. One [reported bug](https://github.com/letilav0/VISE/issues/355) includes in-game measurements of a custom clip, so the route works for others. The game already has injection, pill and med-kit clips, but a name search found none for bandages, tourniquets or stitching. The [animation prototype](../prototype/medical-animations/README.md) generates a left-arm tourniquet from the real bone lengths. The owner played it in the game: it works, with the right knuckles 9.8 to 10.2 cm from the middle of the upper arm in four runs. The F11 tourniquet model also loaded and stayed on the arm, usually within 0.1 cm, with brief lags of up to 12.5 cm. The first version stopped the player walking, and so did the game’s injection. The owner wants to move during both. Reading the game’s code shows that bit 0 of `secondary_flags` puts a clip beside walking. VISE’s `secondary`, `movable` and `upper_body` options set other bits. The owner confirmed walking works that way, but our clip turned the player to walk backwards and the injection’s upper body swayed stiffly. VISE’s clip writer adds a half-turn `skel_root` track unless the clip sets `root_space` to `native`. The game’s `upperbody_filter` also holds the spine still. Every clip now uses the game’s `botharms_filter`, which leaves the root, spine and head to the walk. The owner tested that version and says both look better. In two walking runs of our clip, 0.2 of 20 m was backwards and the knuckles stayed 9.8 to 10.0 cm from the middle of the arm from the pull to the end. All four game clips played while walking, with none of it backwards. While walking, the F11 model usually reads 3 to 5 cm off; that may only be one frame of delay in the reading. F3 now carries the tourniquet model from the pocket, up the arm and leaves it on, replacing the F11 script in the game folder. The owner tried it twice on the female body while walking and could see her putting it on. The male body is untested. F11 now wraps a bandage round the left forearm in 12 seconds, with a roll in the hand and the wraps appearing turn by turn. One hand cannot carry the roll right round its own other arm, so it leaves the roll behind the arm and picks it up from underneath. The owner ran it once in the game, standing still on the female body: the movement seems to work and every piece appeared on time and in place. It also works while sprinting, crouched and jumping. A pistol stayed in the right hand and looked broken, so the script now puts a held weapon away first and stops if one is drawn; the owner confirmed this in the game, including that aiming and shooting are blocked during the bandage. `_HIDE_PED_EQUIPPED_WEAPONS` puts it away in about 0.6 s; switching to `weapon_unarmed` did nothing. The test script refuses in any vehicle, including a motorbike, by its own rule. The bandage model looks really bad, because the jacket sleeve comes through it, one wrap looks see-through and it has no cloth detail. The owner decided to keep it as a **placeholder** and improve it later; the [to-do list](../prototype/medical-props/README.md#to-do-replace-the-bandage-model) says what to fix. `vise.anim.stop` takes its last number as a blend rate, not seconds: 0.25 means four seconds.
- **Attribution.** A setter returning success cannot show whether a debit took effect, changed armor or hid an independent hit. The read-only probe never established any of these outcomes. Keep gameplay observations separate from simulations and proposed acceptance tests.
