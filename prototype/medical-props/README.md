# Medical item models

Throwaway prototype. Can our own item models be loaded and worn in the game? It starts with one tourniquet in three sizes: **packed** for the hand, **arm** and **leg** for a treated limb. **The arm model has loaded in the game and stayed on the left arm. The packed and leg models have not been tried.**

- `tourniquet.py` holds the measurements and writes the OBJ files. The shape is original, based on how windlass tourniquets work.
- `bandage.py` does the same for a bandage: a **roll** for the hand and three **wraps** that sit side by side on the forearm. **These are placeholders**; see [below](#to-do-replace-the-bandage-model).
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

## To do: replace the bandage model

On 2026-12-24 the owner tried the bandage on the female protagonist, in a leather jacket. The animation seems to work, but the model looks really bad. We keep it as a **placeholder** and improve it later. The log shows every piece appearing on time, with the wraps 0.0 cm from the middle of the arm, so the fault is in the models rather than where they are pinned.

What the screenshot shows:

- **The sleeve comes through the bandage.** Large parts of the wraps are hidden inside the jacket, which leaves torn, jagged edges. The wraps are rigid ovals around the bone, but the sleeve is wider, is not centered on the bone and has folds and a zip.
- **The wrap nearest the elbow looks see-through**, drawn as a dot pattern. The cause is unknown. Check the distance fade and near/far settings copied from the donor, and whether showing a hidden object leaves it part-faded.
- **It looks like paper, not cloth.** It is flat white, with hard straight edges and no weave, folds or soft shading.
- **The roll is plain too**, and its loose end is a stiff flat tab that does not lead to the arm.

What to try:

1. Find the real size and center of the sleeve and of a bare forearm on both bodies, then shape the wraps to them with some room to spare. One size may not suit both sleeves and bare skin.
2. Find the cause of the dot pattern before remaking the shape.
3. Give it a cloth texture and surface detail. The current method only picks flat colors from the donor's chart, so this needs a way to use our own texture.
4. Round the edges, and make the layers uneven, with creases.
5. Consider a strip of cloth between the roll and the arm.

A new model can keep the same names, origin and direction. Then the script and animation need no change.

## Still to check in the game

Colors, size against sleeves and bare limbs, following a moving arm, distance, and clean removal on cancel and unload. The limb sizes are guesses until then.
