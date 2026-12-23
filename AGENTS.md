# Working on GTA ACE Medical

These instructions apply to humans and AI assistants throughout this repository. Share durable context in [memory/](memory/README.md). A new contributor should be able to resume from a clean clone and GitHub.

## Before working

1. Read [the current position](memory/README.md), check the working tree and identify the requested task. Respect concurrent edits. When working on an older research or prototype branch, read these instructions and memory from current main.
2. Check the [map](https://github.com/VyMajoris/gta-ace-medical/issues/1), the relevant issue, its resolution comments and native blockers. Read [the glossary](CONTEXT.md) when interpreting domain language. Follow the links in memory for the part you need.
3. Use the latest explicit owner direction. Published resolutions hold approved behavior, the live tracker holds status and dependencies, and source and tests show what exists. If they disagree, flag the difference and resolve it before relying on a disputed assumption. Without tracker access, label the cached context as provisional and continue independent work.

## How decisions get made

- During Wayfinder planning, work one decision at a time. Prefer the owner’s named issue. Otherwise take the first open, unassigned, unblocked child in map order. Check for another claim, then assign the chosen issue to the project owner before starting authorized tracker work. Refer to issues by linked title.
- Investigate facts directly. Ask the owner about gameplay choices with a recommendation and a concrete example. Wait for agreement before recording a decision. For a prototype, preserve its branch and the owner’s observations. Separate simulated examples, source findings and live evidence.
- Once authorized, publish a resolution comment, close as completed and add one line linking that comment on the map. Create new decision tickets as map children and use native blocking relationships. Check the result on GitHub. The project workflow works without any local skill installation.

## Before finishing every task

1. Check what another contributor would otherwise need to ask. Update memory **in the same change** as the work, including after issue-only decisions, live trials, failed experiments and changes of direction. If no durable fact changed, leave it alone.
2. Update the [current position](memory/README.md) when the phase, next useful action, blocker or unfinished work changes. Replace stale advice. Date the snapshot when you verify it against GitHub. Include the next observable check. If paused, leave the partial result, outstanding question and safe resume point.
3. For a change of direction, add the reason, evidence, discarded alternative and condition for revisiting it to [the route](memory/route.md). Link the authoritative issue or commit. Mark superseded guidance. For new tools, version constraints or test pitfalls, update [the lab notes](memory/lab.md). Keep definitions in CONTEXT.md.
4. Keep entries short and specific. Preserve owner intent and reproducible facts. Exclude transcripts, private reasoning, credentials, account details, full logs, saves, machine paths and game assets. Only add sanitized data with provenance and limitations.
5. Check changed links, paths, examples and the diff. Keep the entry files pointing to this guide. Include shared updates in the authorized commit or PR and report anything still local. On a throwaway branch, make durable knowledge reachable from main. A GitHub-only change still deserves a memory update when it affects the route.

A useful entry answers **what changed, why, what proves it, what remains uncertain and where to resume**. Skip fields that add nothing. Keep the start page small enough to read every time.
