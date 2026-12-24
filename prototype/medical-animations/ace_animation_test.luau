-- THROWAWAY ANIMATION TEST / VISE 0.9.8 / offline 1.0.2.1
-- F3 applies our tourniquet to the left arm. F3 again stops it, or takes a finished one off.
-- F1 plays the game's own medical clips in turn.
-- Nothing happens before the first press. No HP, inventory or save writes. The one object is the tourniquet.
-- Do not run it beside ace_tourniquet_test.luau: both would claim the same object.
local OURS = {dict = "ace_medical_tourniquet", clip = "apply_left_arm", seconds = 7.0, name = "Our tourniquet, left arm"}
local STOCK = {
    {dict = "ambient@iteminteraction@inject@adrenaline@male@quick@rh", clip = "quick_stimulant_inject", seconds = 4.97, name = "Game: injection"},
    {dict = "gameplay@interaction_prop@inventory@med_kit@open@rh@pocket", clip = "action", seconds = 3.53, name = "Game: med kit from pocket"},
    {dict = "gameplay@interaction_prop@inventory@med_kit@open@2h@hold_rh_mid", clip = "action", seconds = 4.20, name = "Game: open med kit, two hands"},
    {dict = "ambient@iteminteraction@medkit@male@combat", clip = "combat_rh", seconds = 2.83, name = "Game: med kit in a fight"},
}
local STEPS = {{0, "reach"}, {1.0, "slide on"}, {2.6, "pull"}, {3.8, "turn"}, {5.7, "secure"}, {6.1, "lower"}}
-- Out of the pocket, onto the arm, and the point after which stopping leaves it on.
local TAKEN, RELEASED, SECURED = 0.45, 2.6, 5.7
local MODEL = "ace_tourniquet_arm"
-- Where the model sits in the right hand and on the left upper arm, in each bone's own frame. From carry.py.
local MALE = {
    hand = {off = {0.0887, -0.0126, -0.1011}, axes = {{-0.9906, -0.0417, -0.1304}, {-0.1364, 0.2198, 0.9660}, {-0.0116, 0.9746, -0.2234}}},
    arm = {off = {0.1498, 0, 0}, axes = {{0, 0, -1}, {0.4590, 0.8884, 0}, {0.8884, -0.4590, 0}}},
}
local FEMALE = {
    hand = {off = {0.0323, -0.0109, -0.1052}, axes = {{-0.9869, -0.0949, -0.1304}, {-0.1480, 0.2122, 0.9660}, {-0.0641, 0.9726, -0.2234}}},
    arm = {off = {0.1359, 0, 0}, axes = {{0, 0, -1}, {0.4106, 0.9118, 0}, {0.9118, -0.4106, 0}}},
}
local FEMALE_ARM_BONE = 115 -- skel_l_upperarm's index on the female skeleton; it is 117 on the male
local START_WAIT, BLEND = 6, 0.25
-- Bit 0 of secondary_flags puts a clip beside walking instead of in its place.
-- VISE's own `secondary` and `upper_body` options set other bits and do not do this in 1.0.2.1.
local BESIDE_WALKING = 1
-- The game's own bone filter: collarbones to fingertips. The walk keeps the root, legs, spine and head.
-- "upperbody_filter" also takes the spine, and the body then sways stiffly with each step.
local ARMS_ONLY = "botharms_filter"

local BodyProp = require("body_prop")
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

-- The tourniquet. body_prop asks for the object, pins it and deletes it. We say which bone, and where on it.
local band = {prop = nil, retired = {}, wanted = false, side = "hand", places = nil, bones = nil, seen = nil, shown = false}

function band.make()
    local w = BodyProp.new({models = {MODEL}, log = log, bone = band.bones.hand, height = 1.2,
        storage_key = "ace_band_fit", place_key = "ace_band_place"})
    -- Measured in 1.0.2.1 by the first tourniquet test, so there is no need to stand still first.
    w.fit = {order = 2, unit = "rad", perm = 3, frame = "bone"}
    w.kept_place = function()
        local at = band.places[band.side]
        return at.off, at.axes
    end
    return w
end

-- Starts a new one in the right hand, unseen until it leaves the pocket.
function band.begin(ped)
    band.wanted = false
    if native("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(MODEL)) ~= true then
        log("tourniquet model not loaded, playing the movement without it")
        return
    end
    local arm, hand = boneIndex(ped, "skel_l_upperarm"), boneIndex(ped, "skel_r_hand")
    if type(arm) ~= "number" or type(hand) ~= "number" or arm < 0 or hand < 0 then
        log("tourniquet bones not found, playing the movement without it")
        return
    end
    band.places = if arm == FEMALE_ARM_BONE then FEMALE else MALE
    band.bones = {hand = hand, arm = arm}
    band.side = "hand"
    if band.prop then
        band.prop:remove("starting again")
        if band.prop.stage == "given_up" then
            table.insert(band.retired, band.prop) -- still cleans up an object that arrives late
            band.prop = nil
        end
    end
    band.prop = band.prop or band.make()
    band.prop.bone, band.prop.want_bone = hand, hand
    band.shown, band.wanted = false, true
    log(string.format("tourniquet for the %s body, hand bone %d, arm bone %d", if band.places == FEMALE then "female" else "male", hand, arm))
end

function band.toArm()
    local w = band.prop
    if not w or band.side == "arm" then return end
    band.side = "arm"
    w.bone, w.want_bone = band.bones.arm, band.bones.arm
    -- Earlier stages pin it here by themselves.
    if w.obj and (w.stage == "worn" or w.stage == "final") then
        w:pin_at(band.places.arm.off, band.places.arm.axes)
    end
end

function band.update(dt, ped)
    for _, old in band.retired do old:update(dt, false) end
    local w = band.prop
    if not w then return end
    if band.wanted and w.ped and ped ~= w.ped and w.obj then
        band.wanted = false
        log("tourniquet removed, the character changed")
    end
    w:update(dt, band.wanted)
    if w.obj ~= band.seen then -- a new object: hide it until it is due
        band.seen = w.obj
        if w.obj and not band.shown then native("ENTITY::SET_ENTITY_VISIBLE", "h,b->", w.obj, false) end
    end
    if band.wanted and w.stage == "given_up" then
        band.wanted = false
        log("tourniquet did not attach")
    end
end

function band.show()
    local w = band.prop
    if band.shown or not (band.wanted and w and w:is_worn()) then return false end
    band.shown = true
    native("ENTITY::SET_ENTITY_VISIBLE", "h,b->", w.obj, true)
    return true
end

-- How far the middle of the loop is from the left arm's own line.
function band.gap(ped)
    local w = band.prop
    if not (band.shown and w and w.obj) then return "no tourniquet" end
    local at = w:frame(w.obj)
    local s, e, h = boneAt(ped, "skel_l_upperarm"), boneAt(ped, "skel_l_forearm"), boneAt(ped, "skel_l_hand")
    if not (at and s and e and h) then return "tourniquet unreadable" end
    local best = math.huge
    for _, part in {{s, e}, {e, h}} do
        local p, q, dot, long = part[1], part[2], 0, 0
        for i = 1, 3 do
            dot += (at.o[i]-p[i]) * (q[i]-p[i])
            long += (q[i]-p[i])^2
        end
        local k = math.clamp(dot / long, 0, 1)
        best = math.min(best, apart(at.o, {p[1]+(q[1]-p[1])*k, p[2]+(q[2]-p[2])*k, p[3]+(q[3]-p[3])*k}))
    end
    return string.format("tourniquet %s, %.1f cm from the arm's middle line", if band.side == "hand" then "in the hand" else "on the arm", best * 100)
end

local now, nextStock = nil, 1

local function finish(why, quiet)
    local run = now
    if not run then return end
    now = nil
    -- Stopped before it is secured: it does not stay on.
    if run.what == OURS and (run.t or 0) < SECURED then band.wanted = false end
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
    if what == OURS then band.begin(ped) end
    local r = anim("play", ped, what.dict, what.clip,
        {secondary_flags = BESIDE_WALKING, filter = ARMS_ONLY,
            loop = false, blend_in = BLEND, blend_out = BLEND, timeout = START_WAIT})
    log("asked for " .. what.name .. " / " .. tostring(r and r.status))
    if not r or r.status == "unavailable" then finish(what.name .. " could not be played.") end
end

vise.on_tick(function(dt)
    if vise.input.just_pressed("F3") then
        if now and now.what == OURS then
            finish("Animation stopped.")
        elseif band.wanted then
            band.wanted = false
            tell("Tourniquet taken off.")
        else
            start(OURS)
        end
    elseif vise.input.just_pressed("F1") then
        local what = STOCK[nextStock]
        nextStock = nextStock % #STOCK + 1
        start(what)
    end
    band.update(dt, player())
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
    if run.what == OURS then
        if run.t >= RELEASED then band.toArm() end
        if run.t >= TAKEN and band.show() then log(string.format("%.1f s tourniquet appears in the %s", run.t, band.side)) end
    end
    if run.what == OURS and STEPS[run.step + 1] and run.t >= STEPS[run.step + 1][1] then
        run.step += 1
        log(string.format("%.1f s %s / %s / %s", run.t, STEPS[run.step][2], reach(run.ped), band.gap(run.ped)))
        run.gapAt = run.t + 0.6
    elseif run.gapAt and run.t >= run.gapAt then
        run.gapAt = nil
        log(string.format("%.1f s %s", run.t, band.gap(run.ped)))
    end
    run.missed = if playing then 0 else run.missed + 1
    if run.missed >= 3 or run.t > run.what.seconds + 1 then
        local early = run.t < run.what.seconds - 0.5
        finish(string.format("%s %s after %.1f s", run.what.name, if early then "was cut short" else "finished", run.t), not early)
    end
end)
vise.on_unload(function(reason)
    if reason ~= "shutdown" then finish("unloaded", true) end
    if band.prop then band.prop:remove(reason) end
    for _, old in band.retired do old:remove(reason) end
end)
log("ready / tourniquet-in-hand version / F3 our tourniquet / F1 game clips")
