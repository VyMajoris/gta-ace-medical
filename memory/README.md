# Resume GTA ACE Medical

**Last checked 2026-12-24.** We are working toward a build-ready specification for solo, offline LMB story mode. The owner approved the body map and interaction rules. A diagnostic probe has run in the game. A disposable VISE version of the browser screen now loads with simulated data. The in-game medical system remains unbuilt.

Read [project guidelines](../AGENTS.md) first. Check the [live map](https://github.com/VyMajoris/gta-ace-medical/issues/1) for changes since this snapshot. [CONTEXT.md](../CONTEXT.md) defines the vocabulary.

## Where to pick up

**Screen decision complete** — [Can the player diagnose and treat two wounds from the medical screen?](https://github.com/VyMajoris/gta-ace-medical/issues/11#issuecomment-8006335205) selects A, the body map. See the [playtest guide](https://github.com/VyMajoris/gta-ace-medical/blob/948bf6b7f87ace08a0fd8b1e76c3236b1f46d4fb/PLAYTEST.md). The browser checks establish simulated outcomes. The owner selected the design without reporting a run through every case.

**Kit and timing decision complete** — [Do the starting kit and treatment times give the player enough time to stabilize?](https://github.com/VyMajoris/gta-ace-medical/issues/18#issuecomment-8030375160) keeps the agreed kit, treatment times and bleeding rate. The owner played the [timed replay](https://github.com/VyMajoris/gta-ace-medical/blob/1e7de0a7ac2e45a49485ef8df3a44f7caeb9834b/prototype/kit-pacing/README.md) and approved, without reporting choosing times. Slow choices can be fatal. During live trials, note how long each choice takes and whether supplies run out early.

**In progress** — [Can LMB run the body map and safely return control to gameplay?](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8016155716) remains open for owner review and independent hardware and lifecycle checks. The owner opened the 4K front view, moved selection and [treated both limbs](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8007371661). [Keyboard and pause trials](https://github.com/VyMajoris/gta-ace-medical/issues/20#issuecomment-8015527261) verified refunds, no catch-up during a paused dressing and one delayed morphine use.

Use the [V5 manual build and trial guide](https://github.com/VyMajoris/gta-ace-medical/blob/c9fdaddfa1691c690910217eafc48617dc2a8c85/LIVE-TRIAL.md). The scripted LMB replay verified safe Back, the repeat warning, tourniquet return, medication release, history and a synthetic focus handoff. A separate active script unload refunded once. Next verify held inputs and actual gameplay control on a physical controller. Check real competing menus, movement after cancellation, other displays and transitions independently. Mouse selection remains disabled.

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

- **Save identity** — [Will the proposed save identity survive a rollback and a character switch?](https://github.com/VyMajoris/gta-ace-medical/issues/13#issuecomment-8037610605) remains open. V1 restored two slots manually but lost B's marker. The [V2 external observer](https://github.com/VyMajoris/gta-ace-medical/tree/8c165d5df2674e88f9910b7cbc51f7738e140d8b/prototype/save-identity/v2) identified nine slots and retained B through six live autosave revisions. The session observer [restored B automatically](lab.md#save-identity-experiment) from J4/L1 to J4/L2 on a fresh live read. Of two new manual saves, the first missed the timing window and the second paired automatically. The second also restored J4/L2 automatically despite a newer J4/L1 autosave. A VISE time change left SARC0009 v2 unbound. The [live Noon retry](lab.md#save-identity-experiment) preserved the working kit and associated SARC0010 v2 with J4/L1 while retaining v1 at J4/L2. Reloading v2 restored J4/L1 from J4/L0 despite two newer autosaves. After a full restart V2 matched the startup autosave at J4/L0 and restored J4/L1 from the manual save. The first autosave after a manual load now records the restored kit, verified on v735. Next agree on the fallback for unknown revisions. Test switching when Jason becomes available. This informs [May medical data be stored inside a GTA story save?](https://github.com/VyMajoris/gta-ace-medical/issues/15), then [Which wound and kit state belongs to each protagonist and save?](https://github.com/VyMajoris/gta-ace-medical/issues/12). Use isolated markers until the storage boundary is settled.
- **Blind observations** — [Can isolated left-arm and right-leg hits be distinguished reliably?](https://github.com/VyMajoris/gta-ace-medical/issues/16#issuecomment-8016411029) has a [V3 field protocol](https://github.com/VyMajoris/gta-ace-medical/blob/b1a856cb8f08d57e7ce0fbc0ce701a050e3e8f53/README.md) and a local reviewer. V3 is installed. Pair F8 markers around each impact, label from an independent view and then reveal. Zero independently scored attempts so far.
- **Health accounting** — [Can scripted bleeding preserve GTA healing, armor and genuine hits?](https://github.com/VyMajoris/gta-ace-medical/issues/17#issuecomment-8032741325) remains open. Single deductions preserved armor. Both one-point runs recovered after 570 ms. Four HP returned in uneven steps over 12.156 s. The cause is unknown. Next use the [30-second recovery probe](https://github.com/VyMajoris/gta-ace-medical/blob/21ffcc7735d4bb13c5fc71b031a19c3e2d6e5d76/bleeding/recovery.luau) for a stationary repeat without recent food and compare with read-only recovery from a genuine hit. See the [trial notes](lab.md#bleeding-controls) before testing sustained loss.
- **Pain effects** — [Can LMB apply and reliably clear pain effects on aim, sprint and movement?](https://github.com/VyMajoris/gta-ace-medical/issues/19) remains independent.

Return to [What gameplay evidence will qualify the MVP for implementation?](https://github.com/VyMajoris/gta-ace-medical/issues/14) when the required evidence is available. Then consolidate the linked decisions into one buildable specification, split it into dependent implementation tasks and build tested slices. The current tracker records decisions and experiments.

**Before leaving**, follow the [memory update checklist](../AGENTS.md#before-finishing-every-task).
