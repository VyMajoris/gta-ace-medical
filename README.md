# Blind limb comparison

[Can isolated left-arm and right-leg hits be distinguished reliably?](https://github.com/VyMajoris/gta-ace-medical/issues/16) needs an independent observation. This disposable branch uses the [original probe’s readings](https://github.com/VyMajoris/gta-ace-medical/tree/bf294fce100b1bc831d30cc015d136021400e0a2) and hides its prediction. Offline LMB 0.8.1, VISE 0.9.8, title 1.0.2.1. It observes health, armor, motion and bone changes. It never applies hits, clears damage flags or changes saves. Normal gameplay still has consequences.

## Capture with the player

1. Keep any existing log private before restarting. Use this branch’s `ace_hit_probe.luau` in `bin/scripts` in place of V2. Leave the bundled library alone. Keep the medical screen closed. Check for the brief F8 prompt or `ACE-START v3 | blind |` in the local log. If needed, use only this branch’s [Live HUD.pyw](Live%20HUD.pyw) with Python 3 and Tk. Older overlays can reveal the answer.
2. Tap **F8** once before each attempt. Check the recording number and segment. Tap F8 again after the event settles. Leave at least 100 ms on each side, preferably a second. F9 hides or shows feedback. F7 has no role. A fade, actor change, lost reading or long gap breaks continuity. Start a fresh pair after an interruption.
3. Independently record the actual region from a clear view or replay, using the protagonist’s own left and right. Record segment, attempt, order and whether the impact was obscured. Keep the planned target separate. Keep an uncertain view uncertain. Do not consult the raw rows or the legacy Review.html until observations are locked.
4. Repeat left arm then right leg, then right leg then left arm. Repeat on the same limb with a separate pair for each hit. Include a cross-limb burst, a fall after a known hit, an armor-only control when available and an idle interval. Label the burst even if only one HP drop appeared. Keep the fall and the preceding hit in distinct pairs.
5. Open [Blind.html](Blind.html) beside [limb.js](limb.js) locally. Choose the complete local `vise.log`. Record every observation, lock, then inspect each comparison. Save the JSON report before leaving. It contains relative evidence and counts. No network or storage service is used. Reloading the page clears the form.
6. To return to the original vehicle and fall probe, restore the linked V2 file. Do not leave both versions active.

## Read the report

Each F8 pair is scoped to one run and segment. The viewer skips V1/V2 and drill sessions. It keeps unfinished pairs separate. Only the lock step reveals losses, timing, status and bone labels. A fresh candidate needs a mapped transition within ±100 ms of one isolated health loss. Matching transitions for the same region can agree. Opposing or unclassified competing changes, overlapping healing, multiple losses, insufficient margin, a tick over 100 ms at the hit or change, or recorded spacing over 150 ms inside the attempt keep it ambiguous. The spacing check is a diagnostic precaution for this 35 ms sampling target.

A stale or absent reading stays unknown. An observed isolated hit without HP loss is missed unless armor alone fell. Same-region matches, opposite-side readings, wrong regions, misses, ambiguous attempts, armor-only observations and incomplete pairs have separate columns. An armor and HP decrease on the same tick uses only the HP loss for scoring. The report preserves observed health, armor, changes, elapsed and tick times and bone age for disagreements. Expand challenges to check the timeline manually. A burst never supplies a guessed bullet count.

Keep uncertain, obscured, burst, fall and no-impact observations out of limb accuracy counts. A match remains provisional until independent review. No minimum accuracy threshold has been approved.

## Reproduce the checks

Run `node test-limb.js <path-to-luau>` with Node and the standalone Luau CLI. An optional second argument writes a new synthetic log for testing the browser. The mock supplies stand-in bone IDs to exercise the actual probe and reporter together. Never install the mock. The five synthetic attempts cover two matches, a stale repeat, an armor-only change and a broken pair. They provide no evidence of actual GTA accuracy.
