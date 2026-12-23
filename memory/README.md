# Resume GTA ACE Medical

**Last checked 2026-12-23.** We are working toward a build-ready specification for solo, offline LMB story mode. The owner approved the body map and interaction rules. A diagnostic probe has run in the game. A disposable VISE version of the browser screen now loads with simulated data. The in-game medical system remains unbuilt.

Read [project guidelines](../AGENTS.md) first. Check the [live map](https://github.com/VyMajoris/gta-ace-medical/issues/1) for changes since this snapshot. [CONTEXT.md](../CONTEXT.md) defines the vocabulary.

## Where to pick up

**Screen decision complete** — [Can the player diagnose and treat two wounds from the medical screen?](https://github.com/VyMajoris/gta-ace-medical/issues/11#issuecomment-8006335205) selects A, the body map. See the [playtest guide](https://github.com/VyMajoris/gta-ace-medical/blob/948bf6b7f87ace08a0fd8b1e76c3236b1f46d4fb/PLAYTEST.md). The browser checks establish simulated outcomes. The owner selected the design without reporting a run through every case.

**In progress** — [Can LMB run the body map and safely return control to gameplay?](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8007371661) is assigned and blocks final readiness. The owner confirmed K opened the interface and W/S moved selection. The revised figure rendered correctly at 4K. Two field dressings took 12 seconds each. The arm stopped bleeding, then the leg remained partially open. Two of four field dressings remained.

Continue the [V3 live trial](https://github.com/VyMajoris/gta-ace-medical/blob/546f9d07c9ae31872e2cfcf008197816fe9a227b/LIVE-TRIAL.md) in offline story mode. VISE logged a pad Back, input release and then movement. Verify held-button behavior separately. Check cancellation and one refund in history, then F6 for delayed medication. Keep untested pause, competing focus, resolution and lifecycle cases explicit. A reload discards the simulated patient.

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
- **Newly unblocked** — [Do the starting kit and treatment times give the player enough time to stabilize?](https://github.com/VyMajoris/gta-ace-medical/issues/18). Start the timed replay at 100 HP and include navigation time. The desktop comparison starts paused at 160 HP in the arm and leg case.

Return to [What gameplay evidence will qualify the MVP for implementation?](https://github.com/VyMajoris/gta-ace-medical/issues/14) when the required evidence is available. Then consolidate the linked decisions into one buildable specification, split it into dependent implementation tasks and build tested slices. The current tracker records decisions and experiments.

**Before leaving**, follow the [memory update checklist](../AGENTS.md#before-finishing-every-task).
