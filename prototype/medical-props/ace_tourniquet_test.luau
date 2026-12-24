-- THROWAWAY TOURNIQUET TEST / VISE 0.9.8 / offline 1.0.2.1
-- Does our own model load, follow the left upper arm and leave cleanly?
-- F11 puts it on and takes it off. Nothing happens before the first press.
-- No HP, inventory or save writes. The one world change is this object.
local KEY = "F11"
local MODEL = "ace_tourniquet_arm"
-- Saving this file reloads it, so these can be tuned while playing.
local ALONG = 0.50 -- place on the upper arm: 0 is the shoulder, 1 the elbow
local OUT = 0.000  -- metres away from the body
local AHEAD = 0.000 -- metres toward the front of the arm

local BodyProp = require("body_prop")
local BONE_AT = "ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE"
local function log(m) vise.log("ACETQ " .. m) end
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

local function sub(a, b) return {a[1]-b[1], a[2]-b[2], a[3]-b[3]} end
local function add(a, b, k) return {a[1]+b[1]*k, a[2]+b[2]*k, a[3]+b[3]*k} end
local function dot(a, b) return a[1]*b[1] + a[2]*b[2] + a[3]*b[3] end
local function cross(a, b) return {a[2]*b[3]-a[3]*b[2], a[3]*b[1]-a[1]*b[3], a[1]*b[2]-a[2]*b[1]} end
local function unit(a)
    local l = math.sqrt(dot(a, a))
    return {a[1]/l, a[2]/l, a[3]/l}
end

local function tag(name) -- the game reads the 32-bit hash as a signed number
    local h = bit32.band(vise.joaat(name), 0xffffffff)
    return if h >= 0x80000000 then h - 0x100000000 else h
end
local function player()
    local p = native("PLAYER::PLAYER_PED_ID", "->h")
    return if p and vise.native.handle_valid(p) then p else nil
end
local function boneAt(ped, i)
    local x, y, z = native(BONE_AT, "h,i32->v3", ped, i)
    if type(x) ~= "number" or (x == 0 and y == 0 and z == 0) then return nil end
    return {x, y, z}
end

local prop, retired = nil, {}
local wanted, shoulder, elbow = false, nil, nil

-- Finds the bones and checks they really are a left upper arm.
local function findArm(ped)
    local a = native("PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, tag("skel_l_upperarm"))
    local b = native("PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, tag("skel_l_forearm"))
    if type(a) ~= "number" or type(b) ~= "number" or a < 0 or b < 0 or a == b then return "bones not found" end
    local p, q = boneAt(ped, a), boneAt(ped, b)
    if not p or not q then return "bone positions unreadable" end
    local v = sub(q, p)
    local length = math.sqrt(dot(v, v))
    log(string.format("bones %d and %d, upper arm %.1f cm", a, b, length * 100))
    if length < 0.15 or length > 0.45 then return "that is not an upper arm" end
    local x, y, z = native("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, 0, 0)
    local rx, ry, rz = native("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 1, 0, 0)
    if type(x) ~= "number" or type(rx) ~= "number" then return "body position unreadable" end
    if dot(sub(p, {x, y, z}), {rx-x, ry-y, rz-z}) >= 0 then return "that shoulder is on the right" end
    shoulder, elbow = a, b
    return nil
end

local function make()
    local w = BodyProp.new({
        models = {MODEL}, log = log, bone = shoulder,
        storage_key = "ace_tq_fit", place_key = "ace_tq_place_l_arm",
        on_worn = function() tell("Tourniquet on. " .. KEY .. " removes it.") end,
    })
    w.sig = string.format("%s|%.3f|%.3f|%.3f", MODEL, ALONG, OUT, AHEAD):gsub("|", "/")
    -- The library places things on an upright body. Take the place from the arm instead.
    -- It is stored in the bone's own frame, so the pose at this moment does not matter.
    w.target = function(self, body)
        local p, q = boneAt(self.ped, shoulder), boneAt(self.ped, elbow)
        local right = {body.m[1][1], body.m[2][1], body.m[3][1]}
        local up = {body.m[1][3], body.m[2][3], body.m[3][3]}
        if not p or not q then return self.lastWhere or add(body.o, up, 1.5), self.lastAxes or body.m end
        local z = unit(sub(p, q)) -- along the limb, toward the shoulder
        local out = add({0, 0, 0}, right, -1)
        out = add(out, z, -dot(out, z))
        if dot(out, out) < 0.04 then out = add(up, z, -dot(up, z)) end -- arm held straight out
        local y = unit(out) -- the windlass faces away from the body
        local x = cross(y, z)
        local where = add(add(add(p, sub(q, p), ALONG), y, OUT), x, AHEAD)
        local m = {{x[1], y[1], z[1]}, {x[2], y[2], z[2]}, {x[3], y[3], z[3]}}
        self.lastWhere, self.lastAxes = where, m
        -- Ask for the object above the head, clear of the body. It is pinned once it exists.
        if self.stage == "none" then return add(where, up, 0.8), m end
        return where, m
    end
    return w
end

local function toggle()
    if wanted then
        wanted = false
        tell("Tourniquet off.")
        return
    end
    local ped = player()
    if not ped then tell("Tourniquet: no player yet.") return end
    if native("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(MODEL)) ~= true then
        tell("Tourniquet model not loaded. Restart the game with both model files in mods/stream/addon.")
        return
    end
    local why = findArm(ped)
    if why then tell("Tourniquet: " .. why .. ".") return end
    if prop and prop.stage == "given_up" then
        table.insert(retired, prop) -- still cleans up an object that arrives late
        prop = nil
    end
    if prop then prop.bone, prop.want_bone = shoulder, shoulder else prop = make() end
    wanted = true
    log("asked for / stand still, on foot")
end

local worn, gaveUp, since = false, false, 0
vise.on_tick(function(dt)
    if vise.input.just_pressed(KEY) then toggle() end
    for _, old in retired do old:update(dt, false) end
    if not prop then return end
    if wanted and prop.ped and player() ~= prop.ped then
        wanted = false
        tell("Tourniquet off. The character changed.")
    end
    prop:update(dt, wanted)
    if prop.stage == "given_up" and wanted then
        wanted = false
        tell("Tourniquet did not attach. See ACETQ in vise.log.")
    end
    -- Once a second, how far the object is from its place on the arm.
    since += dt
    if prop:is_worn() and since >= 1 then
        since = 0
        local body, now = prop:frame(prop.ped), prop:frame(prop.obj)
        if body and now then
            local where, axes = prop:target(body)
            local d = sub(now.o, where)
            local along = now.m[1][3]*axes[1][3] + now.m[2][3]*axes[2][3] + now.m[3][3]*axes[3][3]
            log(string.format("worn, %.1f cm off, %.0f degrees off the arm", math.sqrt(dot(d, d)) * 100,
                math.deg(math.acos(math.clamp(along, -1, 1)))))
        end
    end
end)
vise.on_unload(function(reason)
    if prop then prop:remove(reason) end
    for _, old in retired do old:remove(reason) end
    log("unloaded " .. tostring(reason))
end)
log("ready / " .. KEY .. " toggles / model " .. MODEL)
