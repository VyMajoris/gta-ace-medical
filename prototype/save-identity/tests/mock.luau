-- Simulated VISE host. It proves script logic only, never game behavior.
local game, disk, logs, tick, press
local function clone(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = clone(x) end
    return t
end
local function reset()
    disk, logs = {}, {}
    game = {ms = 0, clock = 100000, bank = 500, who = 0x072B3FF4, ped = "ped1", writes = 0,
        pending = false, fade = false, swap = false, failWrites = false, noCounter = false}
end
local reads = {
    ["SCRIPT::_SAVEGAME_IS_LOAD_PENDING"] = {"->b", function() return game.pending end},
    ["CAMERA::IS_SCREEN_FADED_OUT"] = {"->b", function() return game.fade end},
    ["PLAYER::PLAYER_PED_ID"] = {"->h", function() return game.ped end},
    ["PLAYER::_GET_PLAYER_CHARACTER_SWAP_ACTIVE"] = {"->b", function() return game.swap end},
    ["PLAYER::_GET_PLAYER_CHARACTER_HASH"] = {"i32->u32", function() return game.who end},
    ["CLOCK::_GET_SECONDS_SINCE_BASE_YEAR"] = {"->i32", function() return math.floor(game.clock) end},
    ["VISE::_GET_BANK_BALANCE"] = {"u32->i64", function(a) assert(a == 0, "bank read only") return game.bank end},
    ["VISE::_STORY_SAVE_WRITE_COUNT"] = {"->u64", function()
        if game.noCounter then error("native unavailable") end
        return string.format("0x%016X", game.writes) -- u64 returns are hex strings
    end},
}
local vise
local function boot()
    local down = {}
    vise = {
        log = function(m) assert(#m <= 256, "log too long") table.insert(logs, m) end,
        on_tick = function(f) tick = f end,
        on_unload = function() end,
        perf = {now_ms = function() return game.ms end},
        ui = {on_hud = function() end},
        input = {just_pressed = function(k) local v = down[k] down[k] = nil return v or false end},
        native = {
            available = function() return true end,
            handle_valid = function(h) return h ~= "" end,
            call = function(name, sig, ...)
                local n = reads[name] or error("native outside the read-only list: " .. name)
                assert(n[1] == sig, "signature of " .. name)
                return n[2](...)
            end,
        },
        storage = {
            get = function(k) return clone(disk[k]) end,
            set = function(k, v)
                if game.failWrites then return false end
                disk[k] = clone(v)
                return true
            end,
        },
        gameui = setmetatable({}, {__index = function(_, k) error("story save bridge touched: " .. k) end}),
    }
    press = function(k) down[k] = true end
end
