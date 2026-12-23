# Can LMB and VISE restore the right medical state?

**Yes for persistence. Automatic matching to an arbitrary loaded save remains unproven if story containers must stay untouched.** This review covers LMB 0.8.1, VISE 0.9.8 on Windows and game build 1.0.2.1. No live game or save files were used.

## Two storage options

| Option | What follows the player | Trade-off |
| --- | --- | --- |
| `vise.storage` | An atomic JSON file per script or package, shared across playthroughs. Default limit is 64 KiB. | Keeps story saves untouched. Loading yesterday’s GTA save can leave today’s wounds and kit in the file. [Storage API](https://github.com/letilav0/VISE/blob/v0.9.8/sdk/luau/vise.d.luau#L7379-L7390) · [Persistence scope](https://github.com/letilav0/VISE/blob/v0.9.8/docs/luau-cookbook.md#L1781-L1786) |
| `vise.gameui.save_get` and `save_set` | A named payload of up to 4,096 bytes in subsequent manual saves and autosaves. Loading a story save restores its payload. | Adds data to the story container alongside the game’s own records. Requires a working Windows bridge and an explicit decision to allow container changes. [Save API](https://github.com/letilav0/VISE/blob/v0.9.8/docs/luau-cookbook.md#L1810-L1816) · [LMB container format](https://github.com/larp-more-better/larp-more-better/blob/v0.8.1/crates/larp-hle/src/modules/xgamesave.rs#L1-L15) |

## What a script can infer

- **Slot and playthrough.** The game has 15 manual slots and one autosave. The public Luau save interface exposes a generation and payload. A generation advances on a recognized load, starts at zero and can coalesce repeated reads. It guards against stale writes. It cannot identify a slot or campaign across restarts. [Slot analysis](https://github.com/letilav0/VISE/blob/v0.9.8/docs/re/save-slots.md#L8-L11) · [Luau interface](https://github.com/letilav0/VISE/blob/v0.9.8/sdk/luau/vise.d.luau#L8010-L8015) · [Read logic](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/save_blob.cpp#L185-L209)
- **Protagonist.** VISE’s example checks for a swap and reads the active character hash. Use a recognized, stable character as one part of the key. Defer applying wounds during transitions. [Switcher example](https://github.com/letilav0/VISE/blob/v0.9.8/scripts/examples/protagonist_switcher.luau#L195-L215)
- **Saving and loading.** The optional story write counter counts accepted async submissions. It gives neither the destination nor proof of completion. Load and restore pending flags are candidates for pausing updates. I found no documented guarantee that retrying a checkpoint triggers a story read. [Counter availability](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/story_flow.cpp#L457-L458) · [Submission](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/save_blob.cpp#L583-L605) · [Pending flags](https://github.com/letilav0/VISE/blob/v0.9.8/sdk/luau/vise.d.luau#L5133-L5135)
- **New Game and shutdown.** Pause-menu New Game lacks a verified automatic signal. The reset helper clears all in-memory mod payloads. Unload has restricted access during reload and shutdown. Persist changes as they happen. [New Game caveat](https://github.com/letilav0/VISE/blob/v0.9.8/core/include/vise/save_blob.hpp#L29-L33) · [Unload rules](https://github.com/letilav0/VISE/blob/v0.9.8/docs/luau-cookbook.md#L574-L585)

## Recommendation for the owner-reviewed experiment

Use only isolated mod storage. Even reading a named save payload registers it for future updates, potentially including deletion when absent. [Registration](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/save_blob.cpp#L111-L125) · [Update selection](https://github.com/letilav0/VISE/blob/v0.9.8/core/src/save_blob.cpp#L214-L225)

1. Test with disposable progress. Mark two manual saves and an autosave with different **external** wound and supply markers. Switch protagonists, restart, reload the older slot, retry a checkpoint and start a new story. Record which signals distinguish each case without changing health.
2. Require the right character and revision or an explicit prompt to choose a snapshot. On ambiguous identity, suspend bleeding and spending. Never silently apply the newest record.
3. Test a missing record, an incompatible schema, a failed write and an interrupted treatment. Keep wounds and kit counts together in one versioned snapshot with a previous valid copy. Applying a dressing and consuming it must succeed or roll back together. Let GTA restore health.
4. If manual selection is unacceptable, revisit the container policy. A separate opt-in test would need to verify the bridge, distinguish missing from unreadable payloads and catch stale data after write failure. [Failure behavior](https://github.com/letilav0/VISE/blob/v0.9.8/docs/luau-cookbook.md#L1812-L1816)
