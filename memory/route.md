# How the project got here

[Current position](README.md) · [Lab notes](lab.md) · [Glossary](../CONTEXT.md)

The links below go to the decisions themselves. This page keeps the reasoning behind the choices, especially where an earlier proposal can sound plausible in isolation.

## The question that started it

The owner wanted the player to recognize **which part of the body was hurt** and choose supplies that make sense for that wound. A generic healing item would lose the interesting choice. The recurring test is an injured left arm and right leg. If treating one silently fixes the other, the design has failed even if total HP looks correct.

The first conversation included finding items in the world and buying or looting replacements. Those remain longer-term interests. A fixed kit isolates whether treatment decisions work before introducing an economy. LMB with VISE is the first target. Earlier VODKA troubleshooting and save migration explain the choice of environment. Launcher settings, installation workarounds and the player’s PC configuration are incidental to the mod.

## Three early proposals the owner changed

| Earlier proposal | Why the direction changed |
| --- | --- |
| A small gunshot-only limb demo with a simple selector | The owner wanted melee, falls and collisions, all six regions, and an ACE-style examination and treatment interface. A small **diagnostic** prototype still made sense to test inputs. That prototype never defined the scope of the playable proof. |
| Skip blood management and leave vanilla health alone | The owner meant to defer a separate blood pool. Bleeding must matter immediately through actual GTA health. Eating buys time. The player must still treat the injured region. |
| Session-only wounds and test supplies | Quitting should not heal wounds, reroll outcomes or refill the kit. This raised the harder question of matching an older story save to the correct medical state. Persistent data alone does not solve it. |

Use the [agreed destination and exclusions](https://github.com/VyMajoris/gta-ace-medical/issues/1) when interpreting old conversations. The owner's reference is [ACE3 at the studied revision](https://github.com/acemod/ACE3/tree/2326e9426b7680e575708d8cb301c5518130e000/addons). Study its gameplay behavior and create original code, art and text. The GTA character has one life value and no AI medic. Those differences drive several deliberate departures.

## Why we instrumented the game first

1. [Which hit and health signals can LMB expose reliably?](https://github.com/VyMajoris/gta-ace-medical/issues/2#issuecomment-7992767005) established that values were readable. It could not establish whether a bone belonged to a new hit. We built a read-only probe so the owner could describe a real impact independently of the reported values.
2. The first probe captured a head or pelvis tag long after it was useful. A high-speed wall impact could cost zero player HP. We added motion and contact sampling even when HP stayed flat. That made a scrape, head-on impact, ejection and landing distinguishable in replay.
3. [Can we trust injury location and cause during live play?](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7998129558) settled a minimum evidence standard. The truck is the strongest illustration. Five decreases follow a hand reading that **precedes** the first decrease by 70 ms. The player independently confirmed the right side only. A new bone on the exact damage tick is too strict. A retained bone is too weak.
4. [How should impacts become wounds on six body regions?](https://github.com/VyMajoris/gta-ace-medical/issues/7#issuecomment-7999839246) separates an observation from a game outcome. The surviving fall had no usable bone. Ignoring every such impact would remove real falls from gameplay. Reusing the previous arm tag would blame the old wound. The compromise is one saved inferred region, clearly marked. Never score an inferred location as a successful live identification.

The probe’s 37 loss readings are observations across labeled comparisons. They are neither 37 known hits nor a limb-accuracy benchmark. The [curated timelines](lab.md#reading-the-trial-data) retain the order of changes that aggregate totals hide.

## Why the rules fit together

- **Health and bleeding.** [How should wound bleeding and vanilla healing share one health bar?](https://github.com/VyMajoris/gta-ace-medical/issues/8#issuecomment-8000104915). A single food item preceded two distinct gains. Calculating HP from a cached starting value risks erasing real recovery. Counting every subtraction as a hit could make one bleeding wound generate more wounds. This is why we reconcile against the latest observation and test scripted deductions separately.
- **Wounds and actions.** [How does ACE3 choose wounds and resolve treatments?](https://github.com/VyMajoris/gta-ace-medical/issues/3#issuecomment-7992776515) is reference research. [Which treatments work on each wound, and when does bleeding return?](https://github.com/VyMajoris/gta-ace-medical/issues/9#issuecomment-8000743610) selects the GTA rules. ACE3 reopening is optional. The owner chose it. Solo play with a finite kit made reusable self-stitching important, especially where a dressing is guaranteed to reopen. A tourniquet can hide bleeding while open wounds remain. Preserve that distinction on screen.
- **Pain and function.** [What should pain, morphine and epinephrine do without separate vital signs?](https://github.com/VyMajoris/gta-ace-medical/issues/10#issuecomment-8004792704). The player must be able to recover alone. A short stagger replaces waiting for a rescuer. Morphine reduces perceived pain. Epinephrine temporarily restores function without removing pain. The interface needs to communicate that difference even if control effects prove infeasible.
- **Identity and time.** [Can LMB and VISE identify the right save and persist medical state?](https://github.com/VyMajoris/gta-ace-medical/issues/5#issuecomment-7994166980). A file that survives restart can still attach tomorrow’s spent kit to yesterday’s save. One owner, one protagonist and one matching revision must travel together. The choice of storage mechanism remains open.
- **External JSON proposal.** The owner wants automatic updates on medical changes and continuity across renames. The [restart trial](lab.md#save-identity-experiment) showed why we need a live record plus preserved snapshots for each verified story save revision. Updating a single slot in place would undo rollback. The [V2 experiment](https://github.com/VyMajoris/gta-ace-medical/issues/13#issuecomment-8037610605) pairs title reads with directory revisions. The missed manual save and overwrite left two known revisions without snapshots. The owner approved [testing explicit recovery](https://github.com/VyMajoris/gta-ace-medical/tree/cf2d0cc0b34ad6d8e5c08f9cbcbd5ddb18922b21/prototype/save-identity/v2) for these cases. Auto-restore an exact match. For a verified revision without a record, offer a fresh kit, a confirmed copy of an older record from the same directory if available, or play with the simulation off. Leave ambiguous identity suspended. A nearby timestamp can refer to another playthrough. Revisit automatic association if a reliable campaign or revision signal becomes available.
- **Interaction.** [Which ACE3 medical interactions can VISE reproduce?](https://github.com/VyMajoris/gta-ace-medical/issues/4#issuecomment-7994194660). A working probe overlay established that the player could see feedback. It did not prove a usable treatment menu. Test selection, cancellation and returning control to gameplay. Keyboard and controller are the first reproducible paths. Mouse support needs evidence.
- **Screen layout.** [Can the player diagnose and treat two wounds from the medical screen?](https://github.com/VyMajoris/gta-ace-medical/issues/11#issuecomment-8006335205) records the owner’s choice of A. The body map stays visible beside care, so treating the arm leaves the leg in view. Explicit stock changes distinguish a reservation from an item spent. Preserve B’s ranked queue and C’s guided steps as comparison material. Revisit the layout if live testing shows players miss another bleeding region or cannot reach the controls.
- **Kit and pacing.** [Do the starting kit and treatment times give the player enough time to stabilize?](https://github.com/VyMajoris/gta-ace-medical/issues/18#issuecomment-8030375160) keeps the original values. Six of each dressing was considered because it lengthened simulated campaigns. Slower choices hurt survival far more in the simulation, and more dressings do not buy time. Dressing first at 25 s per choice, every wound was treated in 51% of gunfire and 2% of fist fight runs. The fist fight comes from one recording and its simulated player never eats, so it did not justify a rebalance. Revisit if live choices usually exceed about 10 s or supplies run out too early.

## Two calculations worth carrying into the screen

These are illustrations of the accepted rules, with simulated inputs. Recompute them if the linked decisions change.

- **An apparently successful meal.** Start at 100 HP with arm and leg bleeding together at 1.25 HP/s. In 12 active seconds, +32 and +50 alongside −15 leaves **167 HP**. Both wounds can still be open. Apply an arm tourniquet at that instant. A pause costs nothing and the leg alone costs 5 HP over the next 12 active seconds. Show why the player now has **162 HP**.
- **The cost of finding an action.** Two large velocity wounds on one arm take 12 seconds for elastic, 12 for hemostatic on the remaining half and 5 to secure the matching group. That is **29 active seconds** before navigation or interruptions. At the agreed maximum combined rate, 100 HP lasts only 12 seconds. These are different scenarios. Compare choices and remaining time before changing balance.

## How to work with the owner

The owner has tested events directly and corrected interpretations, including which side the truck hit and how many food items were used. Ask for an independent report of what happened, then compare it with the trace. For design choices, offer a concrete recommendation and the consequence in play. Use the owner’s latest correction. Avoid reopening a settled decision just because a new assistant lacks the original conversation.
