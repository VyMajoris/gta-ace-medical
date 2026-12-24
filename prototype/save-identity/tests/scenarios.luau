local function run(seconds)
    for _ = 1, seconds * 10 do
        game.ms += 100
        game.clock += 3
        tick()
    end
end
local function key(k, times) for _ = 1, times or 1 do press(k) run(0.1) end end
local function start() boot() start_script() run(3) end
local function has(text)
    for i = #logs, 1, -1 do if string.find(logs[i], text, 1, true) then return logs[i] end end
    return nil
end
local function expect(text) if not has(text) then error("missing log: " .. text .. "\n" .. table.concat(logs, "\n"), 2) end end
local function tokens(j, l)
    local t = disk.state.tokens
    if t.jason ~= j or t.lucia ~= l then error("kit J" .. t.jason .. "/L" .. t.lucia, 2) end
end
local function save(times) key("F2", times) local s = clone(game) game.writes += 1 run(1) return s end
local function load(s) game.clock, game.bank, game.who = s.clock, s.bank, s.who run(3) end

local tests = {}
function tests.rollback_restores_older_kit()
    start()
    local a = save(1)
    key("F7", 2) tokens(2, 4)
    run(20)
    local b = save(2)
    run(20)
    load(a) expect("DOUBT clock-back") expect("guess=#1 unique")
    key("F7", 2) key("F4") -- choices are newest first
    expect("VERDICT match reason=clock-back picked=#1:save-A") tokens(4, 4)
    load(b) expect("DOUBT clock-forward")
    key("F7") key("F4") expect("picked=#2:save-B") tokens(2, 4)
end
function tests.switch_keeps_separate_tokens()
    start() key("F7")
    game.who, game.ped = 0xD058819F, "ped2" run(1)
    key("F7", 2) tokens(3, 2)
    expect("SWITCH jason>lucia") assert(not has("DOUBT"))
end
function tests.restart_never_applies_silently()
    start() local a = save(1) key("F7", 3) tokens(1, 4)
    game.writes = 0 start() expect("DOUBT start")
    key("F2") tokens(1, 4)
    load(a) key("F7") key("F4") tokens(4, 4)
end
function tests.no_spending_in_doubt()
    start() save(1) run(20) game.clock -= 90000 run(3)
    key("F7", 3) tokens(4, 4) expect("guess=- none")
end
function tests.same_moment_is_ambiguous()
    start() save(1) key("F7") save(2)
    start() expect("ambiguous-2")
    key("F7", 2) key("F4") expect("VERDICT ambiguous") tokens(4, 4)
end
function tests.bank_splits_same_moment()
    start() local a = save(1) game.bank = 400 save(2)
    load(a) start() expect("guess=#1 unique")
end
function tests.new_game()
    start() save(1) key("F7", 2) game.clock = 500 run(3)
    key("F7", 3) key("F4") expect("VERDICT none-ok reason=clock-back picked=new-game") tokens(4, 4)
end
function tests.load_pending_signal()
    start() save(1) game.pending = true run(1) game.pending = false run(3)
    expect("DOUBT load-pending") key("F7") key("F4") expect("VERDICT match")
end
function tests.player_reports_undetected_load()
    start() save(1) key("F7") key("F2", 3) key("F4")
    expect("UNDETECTED load-A") run(3) key("F7") key("F4") tokens(4, 4)
end
function tests.save_during_doubt_is_held()
    start() local a = save(1) key("F7") run(20) load(a)
    game.writes += 1 run(1) expect("SAVE-HELD") assert(#disk.state.saves == 1)
    key("F7") key("F4") assert(#disk.state.saves == 2) assert(disk.state.saves[2].tokens.jason == 4)
end
function tests.failed_write_spends_nothing()
    start() key("F7") game.failWrites = true key("F7") expect("WRITE-FAILED") tokens(3, 4)
    game.failWrites = false key("F7") tokens(2, 4)
end
function tests.bad_state_uses_previous()
    start() key("F7", 2) disk.state = {schema = 1, tokens = "broken"}
    start() expect("record=recovered") key("F7") key("F4") tokens(3, 4)
end
function tests.newer_schema_left_alone()
    disk.state = {schema = 9, secret = true} start() key("F7") key("F4")
    expect("record=newer-schema") assert(disk.state.secret and disk.previous == nil)
end
function tests.no_counter_uses_manual_mark()
    game.noCounter = true start() key("F2") key("F4") expect("MANUAL save-A") expect("SAVE #1 save-A")
end
function tests.pause_is_not_a_load()
    start() game.ms += 600000 run(1) assert(not has("DOUBT"))
end
function tests.saves_are_bounded()
    start() for _ = 1, 30 do game.writes += 1 run(0.1) end
    assert(#disk.state.saves == 24 and disk.state.saves[24].id == 30)
end

local names, failed = {}, 0
for n in pairs(tests) do table.insert(names, n) end
table.sort(names)
for _, n in ipairs(names) do
    reset()
    local ok, err = pcall(tests[n])
    if not ok then failed += 1 end
    print((if ok then "ok    " else "FAIL  ") .. n .. (if ok then "" else "\n" .. tostring(err)))
end
print(#names - failed .. "/" .. #names .. " passed")
if failed > 0 then error("tests failed") end
