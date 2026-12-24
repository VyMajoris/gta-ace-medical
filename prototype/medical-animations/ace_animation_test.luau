-- THROWAWAY ANIMATION TEST / VISE 0.9.8 / offline 1.0.2.1
-- F3 plays or stops our left-arm tourniquet. F1 plays the game's own medical clips in turn.
-- Nothing happens before the first press. No HP, inventory or save writes, no objects.
local OURS = {dict = "ace_medical_tourniquet", clip = "apply_left_arm", seconds = 7.0, name = "Our tourniquet, left arm"}
local STOCK = {
    {dict = "ambient@iteminteraction@inject@adrenaline@male@quick@rh", clip = "quick_stimulant_inject", seconds = 4.97, name = "Game: injection"},
    {dict = "gameplay@interaction_prop@inventory@med_kit@open@rh@pocket", clip = "action", seconds = 3.53, name = "Game: med kit from pocket"},
    {dict = "gameplay@interaction_prop@inventory@med_kit@open@2h@hold_rh_mid", clip = "action", seconds = 4.20, name = "Game: open med kit, two hands"},
    {dict = "ambient@iteminteraction@medkit@male@combat", clip = "combat_rh", seconds = 2.83, name = "Game: med kit in a fight"},
}
local STEPS = {{0, "reach"}, {1.0, "slide on"}, {2.6, "pull"}, {3.8, "turn"}, {5.7, "secure"}, {6.1, "lower"}}
local START_WAIT, BLEND = 6, 0.25
-- Bit 0 of secondary_flags puts a clip beside walking instead of in its place.
-- VISE's own `secondary` and `upper_body` options set other bits and do not do this in 1.0.2.1.
local BESIDE_WALKING = 1
-- The game's own bone filter: collarbones to fingertips. The walk keeps the root, legs, spine and head.
-- "upperbody_filter" also takes the spine, and the body then sways stiffly with each step.
local ARMS_ONLY = "botharms_filter"

local function log(m) vise.log("ACEAN " .. m) end
local function tell(m)
    log(m)
    pcall(function() require("ui_kit_world").notify(m) end)
end
local function native(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    log(name .. " failed: " .. tostring(a))
    return nil
end
local function anim(name, ...)
    local ok, r = pcall(vise.anim[name], ...)
    if ok then return r end
    log(name .. " failed: " .. tostring(r))
    return nil
end
local function player()
    local p = native("PLAYER::PLAYER_PED_ID", "->h")
    return if p and vise.native.handle_valid(p) then p else nil
end

local function boneIndex(ped, name)
    local h = bit32.band(vise.joaat(name), 0xffffffff)
    return native("PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, if h >= 0x80000000 then h - 0x100000000 else h)
end
local function boneAt(ped, name)
    local i = boneIndex(ped, name)
    if type(i) ~= "number" or i < 0 then return nil end
    local x, y, z = native("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
    if type(x) ~= "number" or (x == 0 and y == 0 and z == 0) then return nil end
    return {x, y, z}
end
local function apart(a, b) return math.sqrt((a[1]-b[1])^2 + (a[2]-b[2])^2 + (a[3]-b[3])^2) end
-- How far the right knuckles are from the middle of the left upper arm.
local function reach(ped)
    local s, e, k = boneAt(ped, "skel_l_upperarm"), boneAt(ped, "skel_l_forearm"), boneAt(ped, "skel_r_finger20")
    if not (s and e and k) then return "bones unreadable" end
    return string.format("right knuckles %.1f cm from the tourniquet", apart(k, {(s[1]+e[1])/2, (s[2]+e[2])/2, (s[3]+e[3])/2}) * 100)
end

local function place(ped)
    local x, y, z = native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    return if type(x) == "number" then {x, y, z} else nil
end

-- True when the shoulders face away from the way the player just moved.
local function backwards(ped, from, to)
    local l, r = boneAt(ped, "skel_l_upperarm"), boneAt(ped, "skel_r_upperarm")
    if not (l and r) then return false end
    return -(r[2]-l[2]) * (to[1]-from[1]) + (r[1]-l[1]) * (to[2]-from[2]) < 0
end

local function inVehicle(ped)
    return native("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false) ~= false
end

local now, nextStock = nil, 1

local function finish(why, quiet)
    local run = now
    if not run then return end
    now = nil
    if native("ENTITY::DOES_ENTITY_EXIST", "h->b", run.ped) == true then
        anim("stop", run.ped, run.what.dict, run.what.clip, 1 / BLEND) -- a rate, not seconds
    end
    if run.t then log(string.format("moved %.1f m during %s, %.1f m of it backwards", run.moved, run.what.name, run.back)) end
    if quiet then log(why) else tell(why) end
end

local function start(what)
    finish("replaced", true)
    local ped = player()
    if not ped then tell("Animation: no player yet.") return end
    if inVehicle(ped) then
        tell("Animation: get out of the vehicle first.")
        return
    end
    if anim("dict_exists", what.dict) ~= true then
        tell(if what == OURS then "Our animation is not loaded. Restart the game with its file in mods/stream/addon."
            else what.name .. " was not found in the game.")
        return
    end
    now = {what = what, ped = ped, waited = 0, t = nil, step = 0, missed = 0, moved = 0, back = 0}
    local r = anim("play", ped, what.dict, what.clip,
        {secondary_flags = BESIDE_WALKING, filter = ARMS_ONLY,
            loop = false, blend_in = BLEND, blend_out = BLEND, timeout = START_WAIT})
    log("asked for " .. what.name .. " / " .. tostring(r and r.status))
    if not r or r.status == "unavailable" then finish(what.name .. " could not be played.") end
end

vise.on_tick(function(dt)
    if vise.input.just_pressed("F3") then
        if now and now.what == OURS then finish("Animation stopped.") else start(OURS) end
    elseif vise.input.just_pressed("F1") then
        local what = STOCK[nextStock]
        nextStock = nextStock % #STOCK + 1
        start(what)
    end
    local run = now
    if not run then return end
    if player() ~= run.ped then finish("Animation stopped. The character changed.") return end
    if inVehicle(run.ped) then finish("Animation stopped. You are in a vehicle.") return end
    local playing = anim("is_playing", run.ped, run.what.dict, run.what.clip) == true
    if not run.t then
        run.waited += dt
        if playing then
            run.t = 0
            tell(run.what.name)
        elseif run.waited > START_WAIT then
            finish(run.what.name .. " did not start. See ACEAN in vise.log.")
        end
        return
    end
    run.t += dt
    local at = place(run.ped)
    if at and run.at then
        local d = apart(at, run.at)
        if d < 2 then -- ignore a teleport
            run.moved += d
            if d > 0.005 and backwards(run.ped, run.at, at) then run.back += d end
        end
    end
    run.at = at
    if run.what == OURS and STEPS[run.step + 1] and run.t >= STEPS[run.step + 1][1] then
        run.step += 1
        log(string.format("%.1f s %s / %s", run.t, STEPS[run.step][2], reach(run.ped)))
    end
    run.missed = if playing then 0 else run.missed + 1
    if run.missed >= 3 or run.t > run.what.seconds + 1 then
        local early = run.t < run.what.seconds - 0.5
        finish(string.format("%s %s after %.1f s", run.what.name, if early then "was cut short" else "finished", run.t), not early)
    end
end)
vise.on_unload(function(reason)
    if reason ~= "shutdown" then finish("unloaded", true) end
end)
log("ready / arms-only version / F3 our tourniquet / F1 game clips")
