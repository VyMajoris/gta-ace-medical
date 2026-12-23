# Can we trust injury location and cause during live play?

Throwaway diagnostic for [the live hit experiment](https://github.com/VyMajoris/gta-ace-medical/issues/6). Offline LMB 0.8.1, VISE 0.9.8, game 1.0.2.1. Observe only. The script never spawns attackers, applies damage, changes health or armor, clears damage flags, or reads or writes story saves. Gameplay itself still has normal consequences.

## Run

1. Copy `ace_hit_probe.luau` into LMB's `bin/scripts`. VISE can hot-load the file when its Luau watcher is enabled. Otherwise start story mode normally. Look for **ACE 2**. Resume gameplay if the menu is paused.
2. If the HUD is missing, check for `ACE-START` and `ACE1` in `bin/vise.log`. With frame generation the HUD callback can be absent. On Windows with Python 3 and Tk, double-click **Live HUD.pyw** once while LMB is running. It follows the log, ignores clicks, appears above the focused game and exits when its window closes or the script unloads. Start this helper again after restarting the game. No graphics changes needed.
3. **F7** cycles the planned case and adds a marker. **F8** adds a marker without changing the case. **F9** hides or shows the panel while sampling continues. Leave the case on free for spontaneous events. A case is a label, never a detected cause.
4. Double-click **Review.html**. Open **bin/vise.log** before the next launch. Reopen to refresh. Export any notes first. The page starts with simulated examples and reads only local files you choose. The export contains selected rows and your notes. Keep the full VISE log private.
5. To stop sampling, move only `ace_hit_probe.luau` outside `bin/scripts`. If the watcher is off, restart the game for this to take effect. No mod storage or separate game profile is created.

## Vehicle and fall trials

Sampling is automatic, including when health stays flat. From **Free**, tap F7 once for **Crash** or twice for **Fall**. Press F8 before the event, then F8 again when the vehicle or character has settled. One marker on either side still helps. Label and marker counters reset on a new segment. The reviewer can jump to the last marker or scan earlier and later cues across segments. Exporting selected rows includes the physics readings.

- **Crash.** Compare ordinary braking on open road with a wall impact at a similar speed in story mode. Check speed before and after contact, deceleration, vehicle body change, occupancy and player HP. The vehicle contact flag can stay on while parked. It is independent of the character's historical vehicle-damage flag. A slowdown can also be braking or a change of direction. No attempt is made to identify the object struck.
- **Fall.** Compare an ordinary jump on level ground with stepping off a ledge on foot. Watch height above ground, vertical speed, air, ragdoll and landing state. Look for changes in the bone and HP at or after landing. A drop is estimated from the highest sampled character position during the episode, including the takeoff tick when available. It can differ from the ledge height.

## Play together

Mark before a trial. Describe the event independently of the HUD. Mark again if you saw an impact without a reading. Compare the immediately preceding and following rows, including context-only changes. Keep separate notes for location and cause. Record unknown if the view was obstructed. A repeated bone after a new impact could be correct or stale.

| Trial | Compare |
| --- | --- |
| Idle, armor-only, eating, regeneration | Look for leftover flags, a bone without health loss and changes in health alone. |
| Left-arm and right-leg shots separately | Check side, time and tag against a clearly visible impact. Repeat on the same limb. |
| Burst across limbs | Count visible impacts and sampled intervals separately. A merged interval is ambiguous. |
| Melee vs gunshot | Compare attacker changes and melee state. A ped flag can occur in either case. |
| Fall alone, then a fall after a shot | Watch falling state before the loss. Check whether the earlier tag persists. |
| Vehicle strike on foot, then an occupant crash | Distinguish vehicle damage history from current occupancy. |
| Switch, load, pause or respawn | Check for a baseline. A same-handle reload without a visible gap may be missed. |

For each trial count matches, wrong regions, missed observations and ambiguous cases separately. A trace alone cannot label an observed hit. Agree with the player on usable evidence and unknown cases before closing the decision.

## Read the trace

Samples run on script ticks. Log a baseline, changes, marks and a five-second idle heartbeat. Moving vehicles get updates at least every 150 ms plus tick scheduling. Airborne motion and the 750 ms after a cue use a 35 ms interval. Health, armor, flags, bone changes and cues are logged on the tick they occur. A new segment starts after a missing player, failed core reading, fade, character/model change, observed return from zero health or a gap over one second. A new run starts at script load. No offline time is simulated.

```text
ACE1 ms frame segment marker case event hp deltaHP armor deltaArmor boneBytes status flags actor boneAgeMs tickGapMs markOrDash candidate
     P2 motionBits cues gameGapMs previousSpeed speed deceleration body bodyChange verticalSpeed aboveGround drop fastestVerticalSpeed
```

- P2 is appended to the same line. The reviewer also accepts the earlier format. A question mark means unavailable or inapplicable. Motion bits show vehicle contact, player contact, airborne, ragdoll and landing in that order. Cues can overlap.
- Speeds are m/s in the trace and km/h for the displayed vehicle speed. Positive deceleration means slowing down, in m/s² from adjacent scalar speeds and elapsed game time. Body is the raw vehicle health reading on this build. Compare the same vehicle across adjacent ticks only. Changes of vehicle, resets or intervals above 250 ms break the comparison. A zero game interval gives no deceleration.
- A vehicle contact rising edge, a speed reduction of at least 2 m/s in one tick, or a body reduction of at least 0.001 highlights a cue. Smaller body fluctuations above 0.00001 in magnitude still trigger a log row. These are experimental logging thresholds. They do not imply an injury.
- On foot the airborne window uses the air or fall flag or a descent faster than 2 m/s. Drop and ground clearance are in meters. Negative vertical speed is downward. The probe keeps drop and peak downward speed for about two seconds after the last airborne tick. Seeing a ragdoll or a landing alone does not guarantee measurable free fall.
- Time is relative to probe start. Deltas and gap refer to the preceding **tick**, which may have no log row. Bone age is time since the last value transition, including a change to no result. A value of -1 means no transition has been seen. The health value comes directly from the game and may differ from the displayed health bar.
- Flags in order are damage by a ped, damage by a vehicle, melee state, falling, in a vehicle. Each is 1, 0 or ? for a failed read. The actor is self, none, unknown or a local sequence label for a change of source. No game handles are exported.
- The probe tries an output buffer on the [catalogued last damage bone call](https://github.com/letilav0/VISE/blob/3e5177ef8791db513c12c6522a041d66af00e963/docs/re-shards/sweep-ped-entity-player-1.0.2.1.md#L293) using [VISE buffer arguments](https://github.com/letilav0/VISE/blob/3e5177ef8791db513c12c6522a041d66af00e963/docs/luau-cookbook.md#L144-L174). It shows eight bytes in memory order. CD is the initial fill. False, read failure and true without an apparent write display as none, error and untouched.
- Candidate = provisional region / skeleton name / index from the current ped. The first four bytes are interpreted as a little-endian name hash and compared with a short list of likely skeleton names. A missing or negative index needs review. Even a valid index cannot prove timing, cause or exact wound location. No fallback to the torso.
- The observed baseline matched `skel_pelvis` at index 1 and retained a vehicle flag across stable samples. This supports displaying candidates and keeping them separate from fresh-hit decisions. Injury accuracy still requires live comparisons.
