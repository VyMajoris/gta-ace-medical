# Resume GTA ACE Medical

**Last checked 2026-12-23.** We are working toward a build-ready specification for solo, offline LMB story mode. The owner approved the pain and medication decision. A diagnostic probe has run in the game. The medical simulation and interactive treatment screen have yet to be built. No owner approval is outstanding for the published decisions.

Read [project guidelines](../AGENTS.md) first. Check the [live map](https://github.com/VyMajoris/gta-ace-medical/issues/1) for changes since this snapshot. [CONTEXT.md](../CONTEXT.md) defines the vocabulary.

## Where to pick up

**Recommended next decision** — [Can the player diagnose and treat two wounds from the medical screen?](https://github.com/VyMajoris/gta-ace-medical/issues/11). All prerequisites were closed at the last check. It was unassigned. Check again before claiming. The owner has approved the behavior, while the layout, bindings and live interaction still need review.

Start with a throwaway interactive screen using simulated state. Give the player a left-arm wound and a bleeding right leg. Ask them to find the injuries, cancel one treatment, then complete it. Can they tell what changed on the arm, why the leg still bleeds, how many items remain and what eating actually did? Show delayed medication on a tourniqueted limb. Try a wrong-region action. Watch for confusion before explaining the UI. Record the owner’s feedback and link the prototype commit. A desktop mock-up can settle comprehension. Verify game input, pause and focus in LMB separately.

## Pick the right source

| Need | Read |
| --- | --- |
| Why this scope, how choices changed, what to avoid reopening | [Design route](route.md) |
| Branches, local setup, test procedure, known traps | [Lab notes](lab.md) |
| Actual timing and counterexamples for simulations | [Selected observations](trials.csv) with the [reading guide](lab.md#reading-the-trial-data) |
| Exact thresholds, actions, timer values or exceptions | Follow **Decisions so far** on the [map](https://github.com/VyMajoris/gta-ace-medical/issues/1). Each link lands on a resolution comment. |
| Work without the original skills or chat | [Project guidelines](../AGENTS.md) include the process and update checklist. |

## Other independent work

The following paths were open at the last check. GitHub owns the current ordering and blockers.

- **Save identity** — [Will the proposed save identity survive a rollback and a character switch?](https://github.com/VyMajoris/gta-ace-medical/issues/13). Claimed 2026-12-23. A [token probe](../prototype/save-identity/README.md) is written and passes simulated checks. **It has not run in the game.** Next, the owner follows its play guide on disposable progress and shares the `ACESAVE` lines. This informs [May medical data be stored inside a GTA story save?](https://github.com/VyMajoris/gta-ace-medical/issues/15), then [Which wound and kit state belongs to each protagonist and save?](https://github.com/VyMajoris/gta-ace-medical/issues/12). Use isolated markers until the storage boundary is settled.
- **Independent live checks** — [Can isolated left-arm and right-leg hits be distinguished reliably?](https://github.com/VyMajoris/gta-ace-medical/issues/16), [Can scripted bleeding preserve GTA healing, armor and genuine hits?](https://github.com/VyMajoris/gta-ace-medical/issues/17) and [Can LMB apply and reliably clear pain effects on aim, sprint and movement?](https://github.com/VyMajoris/gta-ace-medical/issues/19). Each tests a different assumption. A successful screen demo cannot settle them.
- **After the interface** — [Do the starting kit and treatment times give the player enough time to stabilize?](https://github.com/VyMajoris/gta-ace-medical/issues/18). Review time spent navigating as well as action times.

Return to [What gameplay evidence will qualify the MVP for implementation?](https://github.com/VyMajoris/gta-ace-medical/issues/14) when the required evidence is available. Then consolidate the linked decisions into one buildable specification, split it into dependent implementation tasks and build tested slices. The current tracker records decisions and experiments.

**Before leaving**, follow the [memory update checklist](../AGENTS.md#before-finishing-every-task).
