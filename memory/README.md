# Resume GTA ACE Medical

**Last checked 2026-12-23.** We are working toward a build-ready specification for solo, offline LMB story mode. Behavior through pain and medication is approved. A diagnostic probe has run in the game. The first interactive medical screen uses simulated data in a browser. The in-game medical system remains unbuilt.

Read [project guidelines](../AGENTS.md) first. Check the [live map](https://github.com/VyMajoris/gta-ace-medical/issues/1) for changes since this snapshot. [CONTEXT.md](../CONTEXT.md) defines the vocabulary.

## Where to pick up

**In review** — [Can the player diagnose and treat two wounds from the medical screen?](https://github.com/VyMajoris/gta-ace-medical/issues/11) is assigned to the owner. Resume from the [three-layout comparison](https://github.com/VyMajoris/gta-ace-medical/issues/11#issuecomment-8006016443). No layout has been approved. Check for feedback before proposing changes.

Ask which parts of the body map, injury queue or guided steps the owner would keep. Can they explain what happened to the arm, leg, supplies and HP after cancelling, treating and eating? Check the delay under a tourniquet, repeat warning and pain versus function. Agree on bindings, focus, live time and feedback before publishing the decision. Verify actual control capture, pause and safe return to gameplay in LMB separately.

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

- **Save identity** — [Will the proposed save identity survive a rollback and a character switch?](https://github.com/VyMajoris/gta-ace-medical/issues/13). This informs [May medical data be stored inside a GTA story save?](https://github.com/VyMajoris/gta-ace-medical/issues/15), then [Which wound and kit state belongs to each protagonist and save?](https://github.com/VyMajoris/gta-ace-medical/issues/12). Use isolated markers until the storage boundary is settled.
- **Independent live checks** — [Can isolated left-arm and right-leg hits be distinguished reliably?](https://github.com/VyMajoris/gta-ace-medical/issues/16), [Can scripted bleeding preserve GTA healing, armor and genuine hits?](https://github.com/VyMajoris/gta-ace-medical/issues/17) and [Can LMB apply and reliably clear pain effects on aim, sprint and movement?](https://github.com/VyMajoris/gta-ace-medical/issues/19). Each tests a different assumption. A successful screen demo cannot settle them.
- **After the interface** — [Do the starting kit and treatment times give the player enough time to stabilize?](https://github.com/VyMajoris/gta-ace-medical/issues/18). Review time spent navigating as well as action times.

Return to [What gameplay evidence will qualify the MVP for implementation?](https://github.com/VyMajoris/gta-ace-medical/issues/14) when the required evidence is available. Then consolidate the linked decisions into one buildable specification, split it into dependent implementation tasks and build tested slices. The current tracker records decisions and experiments.

**Before leaving**, follow the [memory update checklist](../AGENTS.md#before-finishing-every-task).
