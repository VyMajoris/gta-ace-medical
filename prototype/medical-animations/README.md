# Medical animations

Throwaway prototype. Can the character visibly treat themselves with our own movements? There are two: a **seven-second left-arm tourniquet** and a **twelve-second left-forearm bandage**. **The tourniquet plays in the game while the player walks, facing forward, and the hand meets the arm. The bandage movement also works in the game, but its model is a poor [placeholder](../medical-props/README.md#to-do-replace-the-bandage-model).**

- `tourniquet_left_arm.py` holds the movement. The right palm follows a path given relative to the left arm, and both arms are solved from the real bone lengths. The movement is original.
- `bandage_left_forearm.py` holds the bandage movement, `search_bandage.py` found its arm position and path, and `carry_bandage.py` works out where its models sit.
- `rig.py` reads the bones from a skeleton you extract yourself.
- `check.py` measures reach, wrist bend, speed and distance from the body on the male and female skeletons, and draws the movement.
- `verify_clip.py` reads the finished clip back and compares it with the plan.
- `carry.py` works out where the tourniquet model sits in the right hand and on the left arm, for the male and female bodies.
- `ace_animation_test.luau` plays it in the game, with the model from the [model prototype](../medical-props/README.md).

```sh
openrage --game GAME extract GAME/packs.rpf/packs/base/models/metaped_fragments.rpf/ambient_malebody.#ft -o SKELETON
python tourniquet_left_arm.py --skeleton SKELETON/ambient_malebody.#ft --out OUT/tourniquet.vanim.json
python -I VISE_SOURCE/scripts/stream-anim/zcd_write.py --spec OUT/tourniquet.vanim.json --out OUT
python verify_clip.py --vise VISE_SOURCE --skeleton SKELETON/ambient_malebody.#ft OUT/addon/ace_medical_tourniquet.zcd
python carry.py --skeleton SKELETON/ambient_malebody.#ft SKELETON/ambient_femalebody.#ft
python bandage_left_forearm.py --body f --skeleton SKELETON/ambient_femalebody.#ft --out OUT/bandage_f.vanim.json
python check.py --movement bandage_left_forearm --skeleton SKELETON/ambient_femalebody.#ft --sheet OUT/bandage.png
python carry_bandage.py --skeleton SKELETON/ambient_malebody.#ft SKELETON/ambient_femalebody.#ft
python check.py --skeleton SKELETON/ambient_malebody.#ft --sheet OUT/sheet.png --gif OUT/movement.gif
```

**Never commit the skeleton or the `.vanim.json` and `.zcd` files.** They carry resting angles read from the game. The drawings need Pillow.

## The game test

Put the `.zcd` in `mods/stream/addon` and the script in VISE's `scripts` folder. A new `.zcd` needs a game restart. A changed script reloads by itself. Start on foot with no weapon out, then try walking during each clip.

- **F3** applies our tourniquet. F3 again stops it. Stopping before 5.7 seconds removes the tourniquet; after that it stays on. With one on, F3 takes it off.
- **F11** wraps our bandage. It works the same way, and stays on after 9.9 seconds. Both items can be worn at once, but starting one stops the other part way.
- **A held weapon is put away first**, for all three keys, and the animation starts once the hands are empty. Drawing one part way stops the treatment. The owner saw the pistol stay in her right hand during the bandage, which looked broken. `WEAPON::_HIDE_PED_EQUIPPED_WEAPONS` (`h,i32,b->`, with 2 and false) fixed it: in four runs, three with the bandage and one with the tourniquet, her hands were empty after 0.5 to 0.6 seconds. Starting with empty hands plays straight away. The owner says it works while aiming and while shooting with one hand, and that trying to aim or shoot during the bandage does nothing, as intended. Tell an armed hand by `_IS_PED_HOLDING_WEAPON_AT_ATTACH_POINT` with 0, not by the weapon's name: empty hands read as `weaponspec_unarmed_default` (`5595784F`), and switching to `weapon_unarmed` did nothing.
- **In any vehicle, including a motorbike, it refuses** and asks the player to get out first. That is this test's own rule, not a limit found in the game.
- **F1** plays four of the game's own clips in turn: injection, med kit from a pocket, opening a med kit, and a med kit in a fight.

Lines in `vise.log` start with `ACEAN`. Shortly after each step, ours logs how far each visible model is from the middle of the left arm. An earlier version logged the right knuckles instead. The first game test gave 9.8 to 10.2 cm from the pull to the end, in four runs. The plan predicted 11 to 13 on the male skeleton. Each clip also logs how far the player moved, and how much of that was backwards.

## The tourniquet in the hand

The model leaves the pocket in the right hand at 0.45 seconds, slides over the left hand and up the arm, and moves to the arm bone at 2.6 seconds. It stays on when the clip ends. One fixed grip is enough: the palm's path already carries the loop along the arm.

The clip was built on the male skeleton, so each body has its own grip. With a shared one, the loop would sit 5.7 cm off on the female body. The script tells them apart by the index of the left upper-arm bone: 115 on the female skeleton, 117 on the male. Index 115 and the direction of that bone match a place the first arm test measured in the game.

`body_prop` makes, pins and deletes the object. The object stays hidden until it leaves the pocket. The stick faces the hand that turns it, but does not turn itself. Take `ace_tourniquet_test.luau` out of the `scripts` folder first, since both scripts would claim the same object.

This passes a simulated game that uses the real library and the clip's real bone positions on both bodies. The owner then played it twice in the game on the female body while walking, and could see the tourniquet being put on. Both runs finished, over 21.6 m with none of it backwards. The loop was 1.3 and 3.0 cm from the arm's middle line at 1.6 seconds, and 0.0 cm when the hand let go. Afterwards it read 1.3 to 4.9 cm off while walking. The 0.0 comes from the tick that pins it, so the rest is probably one frame of delay in the reading.

## The bandage

One hand cannot carry a roll all the way round its own other forearm, because the two forearms would have to pass through each other. A search over arm positions found only solutions that crossed. So the hand works as people do: over the top to the hidden side, leave the roll there, come back empty, reach underneath and bring the roll round. It lays three turns from the wrist towards the elbow, tucks the end in and presses it down.

- **Each body has its own clip.** Playing the male clip on the female body would wind the roll about 7 cm from the bandage.
- **The roll changes hands by changing bones.** It is pinned to the right hand while carried, and to the left forearm while it waits. The hand returns to within 0.1 cm of it.
- **The bandage grows in three parts**, one for each turn. The roll disappears as the end is tucked in.
- **In the measurements** nothing is out of reach, the wrists bend at most 46 degrees and the forearms stay at least 8.8 cm apart, middle to middle. The roll passes about 3 cm above the cloth, so it does not touch it.

Both items pass a simulated game on both bodies with the real library and the clips' real bone positions, including every kind of stop. The bandage needs a game restart, because its models and clips are new files.

## What the game already has

A name search of the 1.0.2.1 animation archive found adrenaline injections, pills, med-kit opening and combat med-kit clips. It found none for bandaging, tourniquets or stitching.

## Walking during a clip

The first version held the player in place, for our clip and the game's injection. The game has a main animation slot, which replaces walking, and a secondary slot, which runs beside it. In 1.0.2.1 it chooses by bit 0 of the field VISE calls `secondary_flags`. VISE 0.9.8's `secondary`, `movable` and `upper_body` options set bits in a different field, so they do not select that slot.

- Pass `secondary_flags = 1`, and leave `secondary` and `upper_body` out. The game test confirmed that the player can walk.
- Add `filter = "botharms_filter"` to every clip. The game ships this bone filter in `anim.rpf/anim/filters.rpf/Player.#fd`. It covers the collarbones to the fingertips and the hand helpers, so the walk keeps the root, legs, spine and head.

The second game test, with no filter on ours and `upperbody_filter` on the game's clips, found two faults:

- **Ours turned the player around, to walk backwards.** VISE's `zcd_write.py` adds a `skel_root` track holding a half turn when a clip has none. That suits a clip that replaces walking. Beside walking it turns the whole body. The clip now sets `root_space` to `native`, which leaves the track out, and `verify_clip.py` rejects a file that has it.
- **The game's injection made the upper body sway stiffly.** `upperbody_filter` also takes the spine, neck and head. The spine hangs from the same moving root as the hips, so holding it still carries every step's sway into the shoulders.

The causes come from the clip file, the skeleton and the filter's bone list. The third game test used the arms-only filter with the first `.zcd`, which still had the root track. The owner says both look better. Two runs of ours covered 20 m, 0.2 m of it backwards, and the hand stayed as close as when standing. The rebuilt `.zcd` without the root track has now played three full times over 21.1 m, 0.3 m of it backwards.

## Still to check in the game

The bandage on the male body and on a bare arm. The owner says it works while sprinting, crouched and jumping on the female body; the log has one full run over 63.8 m with no backward steps, and early stops removed every piece. Its [model needs replacing](../medical-props/README.md#to-do-replace-the-bandage-model). Running, crouching and sharp turns with the tourniquet. Both protagonists. Stiffness, especially fingers. The tourniquet: the male body's grip, and that it leaves on every kind of stop. So far only taking off a finished one has been tried.
