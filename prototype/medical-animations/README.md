# Medical animations

Throwaway prototype. Can the character visibly treat themselves with our own movements? It starts with one: a **seven-second left-arm tourniquet**. **It plays in the game while the player walks, facing forward, and the hand meets the arm.**

- `tourniquet_left_arm.py` holds the movement. The right palm follows a path given relative to the left arm, and both arms are solved from the real bone lengths. The movement is original.
- `rig.py` reads the bones from a skeleton you extract yourself.
- `check.py` measures reach, wrist bend, speed and distance from the body on the male and female skeletons, and draws the movement.
- `verify_clip.py` reads the finished clip back and compares it with the plan.
- `ace_animation_test.luau` plays it in the game.

```sh
openrage --game GAME extract GAME/packs.rpf/packs/base/models/metaped_fragments.rpf/ambient_malebody.#ft -o SKELETON
python tourniquet_left_arm.py --skeleton SKELETON/ambient_malebody.#ft --out OUT/tourniquet.vanim.json
python -I VISE_SOURCE/scripts/stream-anim/zcd_write.py --spec OUT/tourniquet.vanim.json --out OUT
python verify_clip.py --vise VISE_SOURCE --skeleton SKELETON/ambient_malebody.#ft OUT/addon/ace_medical_tourniquet.zcd
python check.py --skeleton SKELETON/ambient_malebody.#ft --sheet OUT/sheet.png --gif OUT/movement.gif
```

**Never commit the skeleton or the `.vanim.json` and `.zcd` files.** They carry resting angles read from the game. The drawings need Pillow.

## The game test

Put the `.zcd` in `mods/stream/addon` and the script in VISE's `scripts` folder. A new `.zcd` needs a game restart. A changed script reloads by itself. Start on foot with no weapon out, then try walking during each clip.

- **F3** plays or stops our tourniquet.
- **F1** plays four of the game's own clips in turn: injection, med kit from a pocket, opening a med kit, and a med kit in a fight.

Lines in `vise.log` start with `ACEAN`. During ours, each step logs how far the right knuckles are from the middle of the left upper arm. The first game test gave 9.8 to 10.2 cm from the pull to the end, in four runs. The plan predicted 11 to 13 on the male skeleton. Each clip also logs how far the player moved, and how much of that was backwards.

## What the game already has

A name search of the 1.0.2.1 animation archive found adrenaline injections, pills, med-kit opening and combat med-kit clips. It found none for bandaging, tourniquets or stitching.

## Walking during a clip

The first version held the player in place, for our clip and the game's injection. The game has a main animation slot, which replaces walking, and a secondary slot, which runs beside it. In 1.0.2.1 it chooses by bit 0 of the field VISE calls `secondary_flags`. VISE 0.9.8's `secondary`, `movable` and `upper_body` options set bits in a different field, so they do not select that slot.

- Pass `secondary_flags = 1`, and leave `secondary` and `upper_body` out. The game test confirmed that the player can walk.
- Add `filter = "botharms_filter"` to every clip. The game ships this bone filter in `anim.rpf/anim/filters.rpf/Player.#fd`. It covers the collarbones to the fingertips and the hand helpers, so the walk keeps the root, legs, spine and head.

The second game test, with no filter on ours and `upperbody_filter` on the game's clips, found two faults:

- **Ours turned the player around, to walk backwards.** VISE's `zcd_write.py` adds a `skel_root` track holding a half turn when a clip has none. That suits a clip that replaces walking. Beside walking it turns the whole body. The clip now sets `root_space` to `native`, which leaves the track out, and `verify_clip.py` rejects a file that has it.
- **The game's injection made the upper body sway stiffly.** `upperbody_filter` also takes the spine, neck and head. The spine hangs from the same moving root as the hips, so holding it still carries every step's sway into the shoulders.

The causes come from the clip file, the skeleton and the filter's bone list. The third game test used the arms-only filter with the first `.zcd`, which still had the root track. The owner says both look better. Two runs of ours covered 20 m, 0.2 m of it backwards, and the hand stayed as close as when standing. The rebuilt `.zcd` without the root track has not been played.

## Still to check in the game

The rebuilt `.zcd`. Running and sharp turns during each clip. Both protagonists. Crouching and a drawn weapon. Stiffness, especially fingers. The arm model does not yet appear partway through; F11 in the [model prototype](../medical-props/README.md) shows it separately.
