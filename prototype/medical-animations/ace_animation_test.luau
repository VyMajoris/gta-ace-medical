-- THROWAWAY ANIMATION TEST / VISE 0.9.8 / offline 1.0.2.1
-- F3 applies our tourniquet to the left arm. F11 wraps our bandage round the left forearm.
-- The same key again stops it, or takes a finished one off. F1 plays the game's own medical clips in turn.
-- A held weapon is put away first, and drawing one stops the treatment. Ammo and inventory are not touched.
-- Nothing happens before the first press. No HP, inventory or save writes. The only objects are our models.
-- Do not run it beside ace_tourniquet_test.luau: both would claim the same object.

-- Where each model sits, in the named bone's own frame. From carry.py and carry_bandage.py.
local PLACES = {
    m = {
        hand = {bone = "skel_r_hand", off = {0.0887, -0.0126, -0.1011}, axes = {{-0.9906, -0.0417, -0.1304}, {-0.1364, 0.2198, 0.9660}, {-0.0116, 0.9746, -0.2234}}},
        arm = {bone = "skel_l_upperarm", off = {0.1498, 0, 0}, axes = {{0, 0, -1}, {0.4590, 0.8884, 0}, {0.8884, -0.4590, 0}}},
        roll = {bone = "skel_r_hand", off = {0.0856, 0.0039, -0.0280}, axes = {{0.0745, -0.0767, -0.9943}, {-0.9972, -0.0057, -0.0743}, {0, 0.9970, -0.0769}}},
        left1 = {bone = "skel_l_forearm", off = {0.2023, 0.0359, 0.1071}, axes = {{-0.1687, -0.0806, 0.9824}, {-0.2317, 0.9720, 0.0399}, {-0.9581, -0.2208, -0.1826}}},
        left2 = {bone = "skel_l_forearm", off = {0.1780, 0.0363, 0.1070}, axes = {{-0.1688, -0.0803, 0.9824}, {-0.2314, 0.9720, 0.0397}, {-0.9581, -0.2206, -0.1826}}},
        left3 = {bone = "skel_l_forearm", off = {0.1536, 0.0359, 0.1071}, axes = {{-0.1708, -0.0811, 0.9820}, {-0.2318, 0.9719, 0.0399}, {-0.9576, -0.2208, -0.1848}}},
        wrap1 = {bone = "skel_l_forearm", off = {0.2049, 0, 0}, axes = {{0, 0, -1}, {0.9586, -0.2848, 0}, {-0.2848, -0.9586, 0}}},
        wrap2 = {bone = "skel_l_forearm", off = {0.1799, 0, 0}, axes = {{0, 0, -1}, {0.9586, -0.2848, 0}, {-0.2848, -0.9586, 0}}},
        wrap3 = {bone = "skel_l_forearm", off = {0.1549, 0, 0}, axes = {{0, 0, -1}, {0.9586, -0.2848, 0}, {-0.2848, -0.9586, 0}}},
    },
    f = {
        hand = {bone = "skel_r_hand", off = {0.0323, -0.0109, -0.1052}, axes = {{-0.9869, -0.0949, -0.1304}, {-0.1480, 0.2122, 0.9660}, {-0.0641, 0.9726, -0.2234}}},
        arm = {bone = "skel_l_upperarm", off = {0.1359, 0, 0}, axes = {{0, 0, -1}, {0.4106, 0.9118, 0}, {0.9118, -0.4106, 0}}},
        roll = {bone = "skel_r_hand", off = {0.0846, 0.0073, -0.0302}, axes = {{0.0425, -0.0477, -0.9980}, {-0.9991, -0.0020, -0.0424}, {0, 0.9989, -0.0477}}},
        left1 = {bone = "skel_l_forearm", off = {0.2058, 0.0485, 0.1021}, axes = {{-0.1935, -0.0410, 0.9803}, {-0.1285, 0.9916, 0.0161}, {-0.9727, -0.1229, -0.1972}}},
        left2 = {bone = "skel_l_forearm", off = {0.1811, 0.0488, 0.1019}, axes = {{-0.1858, -0.0406, 0.9818}, {-0.1277, 0.9917, 0.0168}, {-0.9743, -0.1223, -0.1895}}},
        left3 = {bone = "skel_l_forearm", off = {0.1563, 0.0485, 0.1021}, axes = {{-0.1822, -0.0408, 0.9824}, {-0.1277, 0.9917, 0.0175}, {-0.9749, -0.1223, -0.1859}}},
        wrap1 = {bone = "skel_l_forearm", off = {0.2080, 0, 0}, axes = {{0, 0, -1}, {0.9178, -0.3971, 0}, {-0.3971, -0.9178, 0}}},
        wrap2 = {bone = "skel_l_forearm", off = {0.1830, 0, 0}, axes = {{0, 0, -1}, {0.9178, -0.3971, 0}, {-0.3971, -0.9178, 0}}},
        wrap3 = {bone = "skel_l_forearm", off = {0.1580, 0, 0}, axes = {{0, 0, -1}, {0.9178, -0.3971, 0}, {-0.3971, -0.9178, 0}}},
    },
}
local FEMALE_ARM_BONE = 115 -- skel_l_upperarm's index on the female skeleton; it is 117 on the male

-- moves: from this second on, at this place. A piece shows from its first move and goes at `gone`.
-- Stopping before `secured` takes everything off again.
local TOURNIQUET = {
    key = "F3", what = "Tourniquet", name = "Our tourniquet, left arm", seconds = 7.0, secured = 5.7,
    dict = {m = "ace_medical_tourniquet", f = "ace_medical_tourniquet"}, clip = "apply_left_arm",
    steps = {{0, "reach"}, {1.0, "slide on"}, {2.6, "pull"}, {3.8, "turn"}, {5.7, "secure"}, {6.1, "lower"}},
    pieces = {{model = "ace_tourniquet_arm", moves = {{0.45, "hand"}, {2.6, "arm"}}}},
}
local BANDAGE = {
    key = "F11", what = "Bandage", name = "Our bandage, left forearm", seconds = 12.0, secured = 9.9,
    dict = {m = "ace_medical_bandage_m", f = "ace_medical_bandage_f"}, clip = "wrap_left_forearm",
    steps = {{0, "reach"}, {1.5, "hold the end"}, {2.1, "wind"}, {4.5, "second turn"}, {6.75, "third turn"}, {9.1, "tuck in"}, {9.9, "press"}, {11.0, "lower"}},
    pieces = {
        -- The roll waits behind the arm while the hand goes round to the other side.
        {model = "ace_bandage_roll", gone = 9.4, moves = {{0.45, "roll"}, {2.9, "left1"}, {3.85, "roll"}, {5.15, "left2"}, {6.1, "roll"}, {7.4, "left3"}, {8.35, "roll"}}},
        {model = "ace_bandage_wrap1", moves = {{2.55, "wrap1"}}},
        {model = "ace_bandage_wrap2", moves = {{4.5, "wrap2"}}},
        {model = "ace_bandage_wrap3", moves = {{6.75, "wrap3"}}},
    },
}
local OURS = {TOURNIQUET, BANDAGE}
local STOCK = {
    {dict = "ambient@iteminteraction@inject@adrenaline@male@quick@rh", clip = "quick_stimulant_inject", seconds = 4.97, name = "Game: injection"},
    {dict = "gameplay@interaction_prop@inventory@med_kit@open@rh@pocket", clip = "action", seconds = 3.53, name = "Game: med kit from pocket"},
    {dict = "gameplay@interaction_prop@inventory@med_kit@open@2h@hold_rh_mid", clip = "action", seconds = 4.20, name = "Game: open med kit, two hands"},
    {dict = "ambient@iteminteraction@medkit@male@combat", clip = "combat_rh", seconds = 2.83, name = "Game: med kit in a fight"},
}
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

-- One model on the player. body_prop asks for the object, pins it and deletes it. We say which bone, and where on it.
local Piece = {}
Piece.__index = Piece

function Piece.new(spec)
    return setmetatable({spec = spec, prop = nil, retired = {}, wanted = false, at = nil, shown = false, seen = nil, places = nil, bones = nil}, Piece)
end

function Piece:make()
    local w = BodyProp.new({models = {self.spec.model}, log = log, bone = self.bones[self.at.bone], height = 1.2,
        storage_key = "ace_fit", place_key = "ace_place_" .. self.spec.model})
    -- Measured in 1.0.2.1 by the first tourniquet test, so there is no need to stand still first.
    w.fit = {order = 2, unit = "rad", perm = 3, frame = "bone"}
    w.kept_place = function() return self.at.off, self.at.axes end
    return w
end

-- Asks for a new object at its first place, unseen until its time comes. Returns why not, or nil.
function Piece:begin(places, bones)
    self.wanted = false
    if native("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(self.spec.model)) ~= true then return self.spec.model .. " is not loaded" end
    self.places, self.bones, self.at = places, bones, places[self.spec.moves[1][2]]
    if self.prop then
        self.prop:remove("starting again")
        if self.prop.stage == "given_up" then
            table.insert(self.retired, self.prop) -- still cleans up an object that arrives late
            self.prop = nil
        end
    end
    self.prop = self.prop or self:make()
    self.prop.bone = bones[self.at.bone]
    self.prop.want_bone = self.prop.bone
    self.shown, self.wanted = false, true
    return nil
end

function Piece:moveTo(at)
    if at == self.at then return end
    self.at = at
    local w = self.prop
    w.bone = self.bones[at.bone]
    w.want_bone = w.bone
    -- Earlier stages pin it at the new place by themselves.
    if w.obj and (w.stage == "worn" or w.stage == "final") then w:pin_at(at.off, at.axes) end
end

-- Puts the piece where it belongs at t seconds into the clip.
function Piece:follow(t)
    if not self.wanted then return end
    if self.spec.gone and t >= self.spec.gone then
        self.wanted = false
        log(string.format("%.1f s %s put away", t, self.spec.model))
        return
    end
    local due = nil
    for _, m in self.spec.moves do
        if t >= m[1] then due = m[2] end
    end
    if not due then return end
    self:moveTo(self.places[due])
    if not self.shown and self.prop:is_worn() then
        self.shown = true
        native("ENTITY::SET_ENTITY_VISIBLE", "h,b->", self.prop.obj, true)
        log(string.format("%.1f s %s appears at %s", t, self.spec.model, due))
    end
end

function Piece:update(dt, ped)
    for _, old in self.retired do old:update(dt, false) end
    local w = self.prop
    if not w then return end
    if self.wanted and w.ped and ped ~= w.ped and w.obj then
        self.wanted = false
        log(self.spec.model .. " removed, the character changed")
    end
    w:update(dt, self.wanted)
    if w.obj ~= self.seen then -- a new object: hide it until it is due
        self.seen = w.obj
        if w.obj and not self.shown then native("ENTITY::SET_ENTITY_VISIBLE", "h,b->", w.obj, false) end
    end
    if self.wanted and w.stage == "given_up" then
        self.wanted = false
        log(self.spec.model .. " did not attach")
    end
end

-- How far the middle of the model is from the left arm's own line.
function Piece:gap(ped)
    local w = self.prop
    if not (self.wanted and self.shown and w and w.obj) then return nil end
    local at = w:frame(w.obj)
    local s, e, h = boneAt(ped, "skel_l_upperarm"), boneAt(ped, "skel_l_forearm"), boneAt(ped, "skel_l_hand")
    if not (at and s and e and h) then return self.spec.model .. " unreadable" end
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
    return string.format("%s %.1f cm", string.gsub(self.spec.model, "^ace_", ""), best * 100)
end

for _, item in OURS do
    for i, spec in item.pieces do item.pieces[i] = Piece.new(spec) end
end

local function takeOff(item)
    for _, p in item.pieces do p.wanted = false end
end
local function worn(item)
    for _, p in item.pieces do
        if p.wanted then return true end
    end
    return false
end
-- Distances from the middle of the arm, for the log.
local function gaps(item, ped)
    local all = {}
    for _, p in item.pieces do
        local g = p:gap(ped)
        if g then table.insert(all, g) end
    end
    return if #all == 0 then "no model showing" else "from the middle of the arm: " .. table.concat(all, ", ")
end

local function body(ped)
    return if boneIndex(ped, "skel_l_upperarm") == FEMALE_ARM_BONE then "f" else "m"
end

local function putOut(item, ped, who)
    local bones = {}
    for _, name in {"skel_r_hand", "skel_l_upperarm", "skel_l_forearm"} do
        local i = boneIndex(ped, name)
        if type(i) ~= "number" or i < 0 then
            log(name .. " not found, playing the movement without the model")
            return
        end
        bones[name] = i
    end
    for _, p in item.pieces do
        local why = p:begin(PLACES[who], bones)
        if why then log(why .. ", playing the movement without it") end
    end
end

-- A held weapon stays in the right hand through the clip, so it is put away first. This takes about 0.6 s.
-- Do not judge by the current weapon's name: empty hands read weaponspec_unarmed_default (5595784F) in 1.0.2.1, not weapon_unarmed.
local RIGHT_HAND, GIVE_UP = 0, 3 -- WEAPON_ATTACH_POINT_HAND_PRIMARY, seconds
local function armed(ped)
    return native("WEAPON::_IS_PED_HOLDING_WEAPON_AT_ATTACH_POINT", "h,i32->b", ped, RIGHT_HAND) == true
end

local now, nextStock = nil, 1

local function finish(why, quiet)
    local run = now
    if not run then return end
    now = nil
    if run.what.pieces and (run.t or 0) < run.what.secured then takeOff(run.what) end
    if run.asked and native("ENTITY::DOES_ENTITY_EXIST", "h->b", run.ped) == true then
        anim("stop", run.ped, run.dict, run.what.clip, 1 / BLEND) -- a rate, not seconds
    end
    if run.t then log(string.format("moved %.1f m during %s, %.1f m of it backwards", run.moved, run.what.name, run.back)) end
    if quiet then log(why) else tell(why) end
end

local function play(run)
    local what = run.what
    run.asked = true
    if what.pieces then putOut(what, run.ped, run.who) end
    local r = anim("play", run.ped, run.dict, what.clip,
        {secondary_flags = BESIDE_WALKING, filter = ARMS_ONLY,
            loop = false, blend_in = BLEND, blend_out = BLEND, timeout = START_WAIT})
    log("asked for " .. what.name .. " / body " .. run.who .. " / " .. tostring(r and r.status))
    if not r or r.status == "unavailable" then finish(what.name .. " could not be played.") end
end

local function start(what)
    finish("replaced", true)
    local ped = player()
    if not ped then tell("Animation: no player yet.") return end
    if inVehicle(ped) then
        tell("Animation: get out of the vehicle first.")
        return
    end
    local who = body(ped)
    local dict = if what.pieces then what.dict[who] else what.dict
    if anim("dict_exists", dict) ~= true then
        tell(if what.pieces then "Our animation is not loaded. Restart the game with its files in mods/stream/addon."
            else what.name .. " was not found in the game.")
        return
    end
    now = {what = what, who = who, dict = dict, ped = ped, asked = false, waited = 0, t = nil, step = 0, missed = 0, moved = 0, back = 0}
    if armed(ped) then
        log("putting the weapon away")
        native("WEAPON::_HIDE_PED_EQUIPPED_WEAPONS", "h,i32,b->", ped, 2, false)
    else
        play(now)
    end
end

vise.on_tick(function(dt)
    for _, item in OURS do
        if vise.input.just_pressed(item.key) then
            if now and now.what == item then
                finish("Animation stopped.")
            elseif worn(item) then
                takeOff(item)
                tell(item.what .. " taken off.")
            else
                start(item)
            end
        end
    end
    if vise.input.just_pressed("F1") then
        local what = STOCK[nextStock]
        nextStock = nextStock % #STOCK + 1
        start(what)
    end
    local ped = player()
    for _, item in OURS do
        for _, p in item.pieces do p:update(dt, ped) end
    end
    local run = now
    if not run then return end
    if player() ~= run.ped then finish("Animation stopped. The character changed.") return end
    if inVehicle(run.ped) then finish("Animation stopped. You are in a vehicle.") return end
    if not run.asked then
        run.waited += dt
        if not armed(run.ped) then
            log(string.format("hands empty after %.1f s", run.waited))
            run.waited = 0
            play(run)
        elseif run.waited > GIVE_UP then
            finish("Put your weapon away first.")
        end
        return
    end
    if armed(run.ped) then finish("Animation stopped. You drew a weapon.") return end
    local playing = anim("is_playing", run.ped, run.dict, run.what.clip) == true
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
    if run.what.pieces then
        local steps = run.what.steps
        for _, p in run.what.pieces do p:follow(run.t) end
        if steps[run.step + 1] and run.t >= steps[run.step + 1][1] then
            run.step += 1
            run.gapAt = run.t + 0.3 -- pins need a moment to settle
            log(string.format("%.1f s %s", run.t, steps[run.step][2]))
        elseif run.gapAt and run.t >= run.gapAt then
            run.gapAt = nil
            log(string.format("%.1f s %s", run.t, gaps(run.what, run.ped)))
        end
    end
    run.missed = if playing then 0 else run.missed + 1
    if run.missed >= 3 or run.t > run.what.seconds + 1 then
        local early = run.t < run.what.seconds - 0.5
        finish(string.format("%s %s after %.1f s", run.what.name, if early then "was cut short" else "finished", run.t), not early)
    end
end)
vise.on_unload(function(reason)
    if reason ~= "shutdown" then finish("unloaded", true) end
    for _, item in OURS do
        for _, p in item.pieces do
            if p.prop then p.prop:remove(reason) end
            for _, old in p.retired do old:remove(reason) end
        end
    end
end)
log("ready / weapon fix / F3 tourniquet / F11 bandage / F1 game clips")
