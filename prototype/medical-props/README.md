# Medical item models

Throwaway prototype. Can our own item models be loaded and worn in the game? It starts with one tourniquet in three sizes: **packed** for the hand, **arm** and **leg** for a treated limb. **The arm model has loaded in the game and stayed on the left arm. The packed and leg models have not been tried.**

- `tourniquet.py` holds the measurements and writes the OBJ files. The shape is original, based on how windlass tourniquets work.
- `bandage.py` does the same for a bandage: a **roll** for the hand and three **wraps** that sit side by side on the forearm. None has been tried in the game.
- `preview.py` draws them. Its colors only approximate the game's.
- `build.py` converts them with [VISE 0.9.8's stream-prop](https://github.com/letilav0/VISE/blob/v0.9.8/docs/custom-props.md) and replaces the small bounds it copies from the donor.

```sh
python tourniquet.py OUT/obj
python preview.py OUT/preview.png OUT/obj/tourniquet_packed.obj OUT/obj/tourniquet_arm.obj OUT/obj/tourniquet_leg.obj
python build.py --vise VISE_SOURCE --donor DONOR_FOLDER --out OUT
python build.py --item bandage --vise VISE_SOURCE --donor DONOR_FOLDER --out OUT
```

`DONOR_FOLDER` holds the two files that guide extracts with OpenRAGE 0.9.0 from your own game. **Never commit the donor, `.zdr` or `.ztyp` files.** They contain game data. The preview needs numpy and Pillow.

## The arm test

The [animation test](../medical-animations/README.md) now puts this model on by hand and replaces this script. Do not run both.

`ace_tourniquet_test.luau` goes in VISE's `scripts` folder, and the arm's `.zdr` and `.ztyp` in `mods/stream/addon`. Restart the game, stand still on foot and press **F11**. F11 again removes it. It writes nothing to health, inventory or saves. Its lines in `vise.log` start with `ACETQ`. While the tourniquet is on, they give its distance and angle from the arm once a second.

VISE's `body_prop` library is written for things worn on the chest. The test keeps its attachment and cleanup, but takes the place from the shoulder and elbow bones instead. `ALONG`, `OUT` and `AHEAD` move it, and saving the file reloads it.

The script passed VISE's script checker and a simulated game with a swinging arm, failed attachment, late object, unload and character change. The simulation assumes how the game reads bones and attachments, so it cannot confirm the real result.

## Still to check in the game

Colors, size against sleeves and bare limbs, following a moving arm, distance, and clean removal on cancel and unload. The limb sizes are guesses until then.
