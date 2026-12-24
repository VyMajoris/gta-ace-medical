-- THROWAWAY / offline VISE 0.9.8, LMB 0.8.1, title 1.0.2.1
-- Can we tell which story save is loaded without touching the save container?
-- Harmless tokens in vise.storage only. Never use the vise.gameui save calls here:
-- even reading a named payload registers it for later story saves.
local native = vise.native
local okDraw, draw = pcall(require, "ui_kit_draw")
local spriteSeen, hudSeen = false, false
local SCHEMA, START, KEEP = 1, 4, 24
local CLOCK_SLACK = 180   -- game seconds allowed between a save and its load
local JUMP = 120          -- unexplained game-clock change that casts doubt on identity
local SETTLE_MS, BANK_WAIT_MS = 2000, 5000
local people = {[0x072B3FF4] = "jason", [0xD058819F] = "lucia"}
local steps = {"free", "save-A", "save-B", "load-A", "load-B", "load-auto",
    "switch", "checkpoint", "new-game", "restart"}

local record            -- the stored record: tokens, saves, seq
local mode = "boot"     -- boot, trusted, doubt or blocked
local reason, guess, guessWhy, choices, choice = "", nil, "", {}, 1
local pending = {}      -- saves seen while in doubt, recorded once resolved
local stableSince, settled
local last = {}         -- last good reading
local writes
local step, visible, notice = 1, true, ""
local errors = {}
local lines = {"Waiting for story mode"}

local function log(kind, text)
    vise.log(string.sub("ACESAVE " .. kind .. " " .. (text or ""), 1, 250))
end

local function read(name, sig, ...)
    local ok, value = pcall(native.call, name, sig, ...)
    if ok then return value end
    if not errors[name] then
        errors[name] = true
        log("READ-ERROR", name .. " " .. tostring(value))
    end
    return nil
end

local function show(v) return if v == nil then "?" else tostring(v) end
local function kit(t) return "J" .. t.jason .. "/L" .. t.lucia end

-- Storage. One table holds the tokens and every snapshot, so a spend and its
-- history change together. "previous" keeps the last good copy.
local function count(n)
    return type(n) == "number" and n % 1 == 0 and n >= 0
end
local function kitOk(t)
    return type(t) == "table" and count(t.jason) and count(t.lucia)
        and t.jason <= START and t.lucia <= START
end
local function valid(r)
    if type(r) ~= "table" or r.schema ~= SCHEMA or not kitOk(r.tokens)
        or not count(r.seq) or type(r.saves) ~= "table" then return false end
    for _, s in ipairs(r.saves) do
        if type(s) ~= "table" or not count(s.id) or type(s.label) ~= "string"
            or type(s.who) ~= "string" or type(s.clock) ~= "number"
            or (s.bank ~= nil and type(s.bank) ~= "number") or not kitOk(s.tokens) then return false end
    end
    return true
end

local function put(key, value)
    local ok, stored = pcall(vise.storage.set, key, value)
    return ok and stored == true
end

local function commit(nextRecord)
    if put("previous", record) and put("state", nextRecord) then
        record = nextRecord
        return true
    end
    log("WRITE-FAILED", "kept " .. kit(record.tokens))
    notice = "Storage write failed. Nothing changed."
    return false
end

local function changed(tokens, saves, seq)
    return {schema = SCHEMA, tokens = table.clone(tokens or record.tokens),
        saves = saves or record.saves, seq = seq or record.seq}
end

local function loadRecord()
    local state, previous = vise.storage.get("state"), vise.storage.get("previous")
    if valid(state) then record = state return "found" end
    if state == nil and previous == nil then
        record = {schema = SCHEMA, tokens = {jason = START, lucia = START}, saves = {}, seq = 0}
        return "fresh"
    end
    if type(state) == "table" and type(state.schema) == "number" and state.schema > SCHEMA then
        return "newer-schema"
    end
    if valid(previous) then record = previous return "recovered" end
    return "unreadable"
end

local function doubt(why)
    if mode == "doubt" and #pending > 0 then
        log("SAVE-LOST", #pending .. " unresolved")
    end
    pending = {}
    mode, reason, settled, stableSince = "doubt", why, false, nil
    log("DOUBT", why)
end

-- Match by who was active, the game clock and the bank balance at save time.
-- More than one match is ambiguous, never "take the newest".
local function identify(now)
    local found = {}
    for _, s in ipairs(record.saves) do
        if s.who == now.who and math.abs(now.clock - s.clock) <= CLOCK_SLACK
            and (s.bank == nil or now.bank == nil or s.bank == now.bank) then
            table.insert(found, s)
        end
    end
    if #found == 1 then
        if now.bank == nil or found[1].bank == nil then return nil, "incomplete" end
        return found[1], "unique"
    end
    return nil, if #found == 0 then "none" else "ambiguous-" .. #found
end

local function bankStatus(v) return if v == nil then "unavailable" else "available" end
local function snapshot(now, label)
    return {label = label, who = now.who, clock = now.clock, bank = now.bank}
end

local function addSaves(list, tokens)
    local saves, seq = table.clone(record.saves), record.seq
    for _, s in ipairs(list) do
        seq += 1
        s.id, s.tokens = seq, table.clone(tokens)
        table.insert(saves, s)
    end
    while #saves > KEEP do table.remove(saves, 1) end
    return saves, seq
end

local function saveSeen(now, howMany)
    local wanted = steps[step]
    local label = if string.sub(wanted, 1, 5) == "save-" then wanted else "auto?"
    if howMany > 1 then log("SAVE-MERGED", tostring(howMany)) end
    if label ~= "auto?" then step = 1 end
    local s = snapshot(now, label)
    if mode == "doubt" then
        table.insert(pending, s)
        log("SAVE-HELD", label .. " clock=" .. s.clock)
        return
    end
    local saves, seq = addSaves({s}, record.tokens)
    if commit(changed(nil, saves, seq)) then
        log("SAVE", string.format("#%d %s %s clock=%d bank=%s kit=%s", seq, label, s.who,
            s.clock, bankStatus(s.bank), kit(record.tokens)))
        notice = "Recorded save #" .. seq .. " " .. label .. " with " .. kit(record.tokens)
    end
end

local function offer(now)
    settled = true
    guess, guessWhy = identify(now)
    choices, choice = {}, 0
    for i = #record.saves, 1, -1 do table.insert(choices, record.saves[i]) end
    table.insert(choices, "keep")
    table.insert(choices, "new-game")
    log("SETTLED", string.format("%s clock=%d bank=%s guess=%s %s", now.who, now.clock,
        bankStatus(now.bank), if guess then "#" .. guess.id else "-", guessWhy))
end

local function describe(c)
    if c == "keep" then return "No load happened. Keep " .. kit(record.tokens) end
    if c == "new-game" then return "New story. Start with " .. kit({jason = START, lucia = START}) end
    return string.format("Save #%d %s, %s, %s", c.id, c.label, c.who, kit(c.tokens))
end

local function same(a, b) return a.jason == b.jason and a.lucia == b.lucia end

local function confirm(now)
    local c = choices[choice]
    if not c then notice = "Choose a record with F7 first." return end
    local tokens = if c == "keep" then record.tokens
        elseif c == "new-game" then {jason = START, lucia = START} else c.tokens
    local saves, seq = addSaves(pending, tokens)
    local held = #pending
    if not commit(changed(tokens, saves, seq)) then return end
    pending = {}
    local real = type(c) == "table"
    local verdict
    if guess then
        verdict = if guess == c then "match" elseif same(guess.tokens, tokens) then "same-kit" else "WRONG"
    else
        verdict = if guessWhy == "incomplete" then "incomplete" elseif guessWhy ~= "none" then "ambiguous" elseif real then "missed" else "none-ok"
    end
    log("VERDICT", string.format("%s reason=%s picked=%s guess=%s %s dclock=%s dbank=%s kit=%s held=%d",
        verdict, reason, if real then "#" .. c.id .. ":" .. c.label else c,
        if guess then "#" .. guess.id else "-", guessWhy,
        if real then tostring(now.clock - c.clock) else "-",
        if real and now.bank and c.bank then (if now.bank == c.bank then "same" else "changed") else "-",
        kit(tokens), held))
    notice = "Automatic guess: " .. verdict .. (if guess then " (#" .. guess.id .. ")" else " (" .. guessWhy .. ")")
    mode, step = "trusted", 1
end

local function spend(now)
    local left = record.tokens[now.who]
    if not left then notice = "Unknown protagonist. Nothing spent." log("REFUSED", "who") return end
    if left == 0 then notice = "No tokens left for " .. now.who log("REFUSED", "empty") return end
    local after = changed()
    after.tokens[now.who] = left - 1
    if commit(after) then
        log("SPEND", now.who .. " kit=" .. kit(record.tokens))
        notice = now.who .. " spent one token"
    end
end

local function hud(now)
    local help = "F2 step   F7 spend   F4 mark   END hide"
    local out = {"ACE SAVE   " .. string.upper(mode) .. "   step: " .. steps[step]}
    if mode == "blocked" then
        table.insert(out, "Stored record is " .. reason .. ". Left untouched.")
    elseif record then
        table.insert(out, string.format("%s   tokens %s   clock %s   saves %d",
            show(now and now.who), kit(record.tokens), show(now and now.clock), #record.saves))
    end
    if mode == "doubt" then
        table.insert(out, "Which save is this? Spending is off. (" .. reason .. ")")
        if settled then
            table.insert(out, if choice == 0 then "F7 to choose. F4 cannot confirm yet." else choice .. "/" .. #choices .. "  " .. describe(choices[choice]))
            help = "F7 next choice   F4 confirm   F2 step   END hide"
        else
            table.insert(out, "Waiting for the game to settle")
        end
    end
    if notice ~= "" then table.insert(out, notice) end
    table.insert(out, help)
    lines = out
end

local function sample(ms)
    if not native.available() then return nil, "offline" end
    if read("SCRIPT::_SAVEGAME_IS_LOAD_PENDING", "->b") then return nil, "load-pending" end
    if read("CAMERA::IS_SCREEN_FADED_OUT", "->b") then return nil, "fade" end
    local ped = read("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not native.handle_valid(ped) then return nil, "no-player" end
    if read("PLAYER::_GET_PLAYER_CHARACTER_SWAP_ACTIVE", "->b") then return nil, "swap" end
    local hash = read("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
    local clock = read("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR", "->i32")
    if not hash or not clock then return nil, "read-error" end
    if not people[hash] then return nil, "unknown-player" end
    local bank = read("VISE::_GET_BANK_BALANCE", "u32->i64", 0)
    if type(bank) ~= "number" or bank < 0 then bank = nil end
    return {ms = ms, ped = ped, clock = clock, bank = bank,
        who = people[hash] or string.format("other-%08X", hash)}, nil
end

local lastGap, announced
local function update()
    local ms = vise.perf.now_ms()
    if vise.input.just_pressed("END") then visible = not visible end
    if mode == "boot" then
        local result = loadRecord()
        log("START", "schema=" .. SCHEMA .. " record=" .. result)
        if result == "fresh" then
            mode = "trusted"
        elseif result == "found" or result == "recovered" then
            doubt("start")
        else
            mode, reason = "blocked", result
        end
    end

    local now, gap = sample(ms)
    if gap ~= lastGap then
        log("GAP", gap or "clear")
        -- A pending load is the most direct evidence that identity changed.
        if gap == "load-pending" and mode ~= "blocked" then doubt("load-pending") end
        lastGap = gap
    end
    if not now then
        if mode == "doubt" then settled = false end
        stableSince = nil
        hud(nil)
        return
    end

    if mode == "doubt" and last.clock and (last.who ~= now.who or last.ped ~= now.ped or last.bank ~= now.bank) then
        settled, stableSince = false, nil
    end
    if last.clock then
        local game, real = now.clock - last.clock, math.min(ms - last.ms, 5000)
        if game < -5 or game > JUMP + real * 0.06 then
            log("CLOCK-JUMP", string.format("%+d after %dms", game, ms - last.ms))
            if mode ~= "blocked" then doubt(if game < 0 then "clock-back" else "clock-forward") end
        end
        if now.who ~= last.who then log("SWITCH", last.who .. ">" .. now.who) end
        if now.ped ~= last.ped then log("PED-CHANGE", now.who .. " clock=" .. now.clock) end
        if now.bank ~= last.bank then log("BANK", "changed") end
    end
    last = now
    if mode == "blocked" then hud(now) return end

    -- Counts accepted story-save submissions in this process. It names no slot.
    local total = read("VISE::_STORY_SAVE_WRITE_COUNT", "->u64")
    total = tonumber(total)
    if not announced then
        announced = true
        log("READY", string.format("%s kit=%s saves=%d counter=%s bank=%s",now.who,
            kit(record.tokens),#record.saves,if total then "available" else "unavailable",bankStatus(now.bank)))
    end
    if total then
        if writes and total > writes then saveSeen(now, total - writes) end
        writes = total
    end

    if mode == "doubt" and not settled then
        stableSince = stableSince or ms
        local waited = ms - stableSince
        if waited >= SETTLE_MS and (now.bank or waited >= BANK_WAIT_MS) then offer(now) end
    end

    if vise.input.just_pressed("F2") then step = step % #steps + 1 log("STEP",steps[step]) end
    if vise.input.just_pressed("F7") then
        if mode == "trusted" then spend(now)
        elseif settled then choice = choice % #choices + 1 notice = "" end
    end
    if vise.input.just_pressed("F4") then
        local wanted = steps[step]
        if mode == "doubt" then
            if settled then confirm(now) end
        elseif string.sub(wanted, 1, 5) == "load-" or wanted == "new-game" then
            -- The player reports a load that no signal revealed.
            log("UNDETECTED", wanted)
            doubt("player-report")
        elseif string.sub(wanted, 1, 5) == "save-" and not total then
            log("MANUAL", wanted)
            saveSeen(now, 1)
        else
            log("MARK", wanted .. " " .. now.who .. " clock=" .. now.clock)
            notice = "Marked " .. wanted
        end
    end
    hud(now)
end

-- The local LMB renderer can skip on_hud. Use the same sprite path as the hit probe.
local function sprites()
    draw.begin_frame()
    if draw.backend() == "game" then
        local x = math.max(14, draw.width() - 630)
        draw.rect(x, 130, 604, 24 + 27 * #lines, {12,24,31,.95})
        for i, line in ipairs(lines) do
            draw.text(line, x + 14, 142 + 27 * (i-1), {
                size=19, face=if i == 1 then "bold" else "plain",
                color=if i==1 or i==#lines then {100,231,200,1} else {244,247,249,1},
                max_width=576, capline=true
            })
        end
        if not spriteSeen and draw.count() > 1 then spriteSeen=true log("DISPLAY","sprites") end
    end
    draw.end_frame()
end

vise.on_tick(function()
    update()
    if visible and not hudSeen and okDraw then
        local ok = pcall(sprites)
        if not ok then okDraw=false log("DISPLAY", "sprite error") end
    end
end)

vise.on_unload(function(why) log("STOP", why) end)

vise.ui.on_hud(function()
    if not visible or spriteSeen then return end
    if not hudSeen then hudSeen = true log("DISPLAY","hud") end
    vise.ui.draw_rect(520, 54, 560, 14 + 20 * #lines, 0.025, 0.045, 0.065, 0.87, 6)
    for i, line in ipairs(lines) do
        vise.ui.draw_text(533, 42 + 20 * i, line, if i == 1 then 0.35 else 0.93, 0.95, 0.9, 1)
    end
end)
