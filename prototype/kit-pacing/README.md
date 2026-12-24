# Does the kit give you enough time?

Throwaway prototype for [Do the starting kit and treatment times give the player enough time to stabilize?](https://github.com/VyMajoris/gta-ace-medical/issues/18). **Decided:** the owner played it and [kept the agreed values](https://github.com/VyMajoris/gta-ace-medical/issues/18#issuecomment-8030375160).

Open [kit-pacing.html](kit-pacing.html) in a desktop browser. It uses the approved body map with simulated health and supplies. It never touches the game or a save.

## Play

The clock starts on **Start** and runs while you look around. **Review run** shows how long you spent choosing, what it cost and how other orders would have done on the same injuries.

1. **Arm + leg.** Play it dressing first. Press **Same injuries again** and play it tourniquet first. Could you still tell which limb was untreated?
2. **Two wounds, one arm.** Use elastic, then hemostatic, then stitch. Repeat with other dressings. Start one treatment and cancel it.
3. **Reopening under a tourniquet.** Dress the leg first and watch the arm. Was it clear that the arm had reopened?
4. **Last second.** Which action finishes in time?
5. **Truck strike**, then **Fist fight** and **Gunfire burst**. Compare a mild injury with severe ones.
6. **Several encounters, one kit.** Use **Next encounter** when stable. Note when supplies start to change your choices.

Note where you hesitated and any useful option you missed. **Balance** changes the bleeding rate, treatment times and dressing count.

## What simulated players show

`node compare.mjs 2000` runs the page's own model with simple rules for choosing. A pause is the time spent finding and choosing each action. These are bounds on the rules. They say nothing about how easy the screen is to use.

| Case, best dressing on the worst region first | Survives at 3 s | 6 s | 10 s | HP left at 3 s | Dressings |
| --- | ---: | ---: | ---: | ---: | ---: |
| Arm + leg | 100% | 100% | 100% | 77 | 2 |
| Two wounds, one arm | 100% | 100% | 100% | 70 | 2 |
| Gunfire burst | 100% | 100% | 100% | 104 | 4 |
| Fist fight | 95% | 84% | 50% | 34 | 7 |
| Truck strike, mild | 100% | 100% | 100% | 107 | 1 |
| Hard landing | 100% | 100% | 100% | 134 | 1 |
| Last second, 14 HP | 100% | 0% | 0% | 3 | 1 |

### Slower choices

The first table assumes quick choices. In [the owner's first live treatment run](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8007371661), the first dressing began at about 38 s and the second about 17 s after the first ended. That was one run on an unfamiliar screen at 160 simulated HP, so treat these as slow examples. `node compare.mjs 2000 pace` applies the same pause before every action.

| Case, dressing first | 10 s | 17 s | 25 s | 38 s |
| --- | ---: | ---: | ---: | ---: |
| Arm + leg | 100% | 100% | 100% | 83% |
| Two wounds, one arm | 100% | 100% | 100% | 0% |
| Gunfire burst | 100% | 99% | 51% | 1% |
| Fist fight | 50% | 12% | 2% | 0% |

The truck strike and hard landing stay at 100%. Stopping the most bleeding per second, which can put a tourniquet on first, keeps both arm cases at 100% even at 38 s and gunfire at 57%. It does not help the fist fight. **Choosing speed may matter more than kit size.** Check your own times in **Review run**.

### Order, balance and supplies

- **Tourniquet first** leaves 84 HP in both opening cases, against 77 and 70. In the last-second case it still works at a 6 s pause.
- **The fist fight is the hard case.** It leaves 68 HP and many small wounds on the head and torso, where tourniquets cannot help. Using field dressings first survives 74% of the time at 3 s and 33% at 6 s. Bleeding ×0.75 raises the 6 s result from 84% to 93%. Bleeding ×1.25 lowers it to 62%.
- **One kit** lasts a median of 3 encounters dressing first, or 5 when choosing whatever stops the most bleeding per second. With six of each dressing both reach 5. With two of each, 1.

## Limits

- HP losses come from [the observed trials](../../memory/trials.csv). Bullet, punch, fall and collision causes are assigned. Wound types, severity and any missing location are simulated from the [agreed rules](https://github.com/VyMajoris/gta-ace-medical/issues/7#issuecomment-7999839246) and the pinned [ACE3 tables](https://github.com/acemod/ACE3/tree/2326e9426b7680e575708d8cb301c5518130e000/addons).
- One recorded fist fight, with ten losses, is a single sample. Simulated players wait until the last hit, never eat and get no passive regeneration. Eating would help.
- Between encounters HP resets to the level observed in that trial and five minutes pass.
- A wound group uses its average bleeding weight. The approved rules keep each wound separate.
- **Eat** replays one observed trial, +32 and +50 HP. The 220 HP ceiling is a fixture.
