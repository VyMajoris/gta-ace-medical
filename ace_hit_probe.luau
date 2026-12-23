-- THROWAWAY / offline VISE 0.9.8, LMB 0.8.1, title 1.0.2.1
-- Can a change of last damage bone and context identify a fresh hit?
-- Observe only. Never clear damage flags, modify the player or touch a save.
local native = vise.native
local cases = {"free", "left-arm", "right-leg", "repeat", "burst", "melee", "fall",
    "after-shot", "vehicle-strike", "crash", "armor", "healing", "idle"}
local trial, mark, epoch, frame = 1, 0, 0, 0
local visible, painted, announced = true, false, false
local lastActor, actorNumber = nil, 0
local previous, lost, lastLoss, lastBoneChange, lastLogged
local lines = {"Waiting for protagonist"}
local recent = {}
local errors = {}
local start = vise.perf.now_ms()

local function read(name, sig, ...)
    local ok, value = pcall(native.call, name, sig, ...)
    if ok then return value end
    if not errors[name] then
        errors[name] = true
        vise.log("ACE-READ " .. name .. " " .. tostring(value))
    end
    return nil
end

-- The profile calls the second cell u64. Test the output-buffer hypothesis.
-- Keep the first eight bytes in memory order, including untouched CD bytes.
local out = buffer.create(64)
-- Hypothesis: the low four bytes are a case-folded skeleton-name hash.
-- Tag matches are candidates. A positive bone index cannot date a hit.
local tags = {}
local function group(region, names)
    for name in string.gmatch(names, "%S+") do
        local full = "skel_" .. name
        tags[bit32.band(vise.joaat(full), 0xffffffff)] = region .. "/" .. full
    end
end
group("head", "head neck_0 neck_1 jaw")
group("torso", "pelvis spine_root spine0 spine1 spine2 spine3 spine4 spine_0 spine_1 spine_2 spine_3")
for _, s in ipairs({"l", "r"}) do
    local side = if s == "l" then "left" else "right"
    group(side .. "-arm", s .. "_clavicle " .. s .. "_upperarm " .. s .. "_forearm " .. s .. "_hand")
    group(side .. "-leg", s .. "_thigh " .. s .. "_calf " .. s .. "_foot " .. s .. "_toe0")
end
local function candidate(ped, bone)
    if #bone ~= 16 then return "unknown" end
    local match = tags[buffer.readu32(out,0)]
    if not match then return "unknown" end
    local index = read("PED::GET_PED_BONE_INDEX","h,i32->i32",ped,buffer.readi32(out,0))
    return match .. "/" .. tostring(index or "?")
end

local function readBone(ped)
    buffer.fill(out, 0, 205)
    local valid = read("PED::GET_PED_LAST_DAMAGE_BONE", "h,buf->b", ped, out)
    if valid == nil then return "error" end
    if not valid then return "none" end
    local bytes = {}
    for i = 0, 7 do bytes[i+1] = string.format("%02X", buffer.readu8(out, i)) end
    local raw = table.concat(bytes)
    return if raw == "CDCDCDCDCDCDCDCD" then "untouched" else raw
end

local function flag(value)
    if value == nil then return "?" end
    return if value then "1" else "0"
end

local function gap(reason)
    if lost ~= reason then vise.log("ACE-GAP " .. reason .. " frame=" .. frame) end
    previous, lost = nil, reason
    lines = {"Waiting / " .. reason}
end

vise.log("ACE-START v1 | F7 case | F8 mark | F9 HUD")
vise.on_tick(function()
    frame += 1
    if painted and not announced then
        announced = true
        vise.log("ACE-HUD draw callback active")
    end
    local ms = math.floor(vise.perf.now_ms() - start)
    if vise.input.just_pressed("F9") then
        visible = not visible
        vise.log(if visible then "ACE-SHOW" else "ACE-HIDE")
    end
    if not native.available() then gap("offline") return end
    if read("CAMERA::IS_SCREEN_FADED_OUT", "->b") then gap("fade") return end
    local ped = read("PLAYER::PLAYER_PED_ID", "->h")
    if not ped or not native.handle_valid(ped) or not read("ENTITY::DOES_ENTITY_EXIST","h->b",ped) then
        gap("no-player") return
    end
    local model = read("ENTITY::GET_ENTITY_MODEL","h->u64",ped)
    local hp = read("ENTITY::GET_ENTITY_HEALTH","h->i32",ped)
    local armor = read("PED::_GET_PED_TOTAL_ARMOUR","h->f32",ped)
    if not model or not hp or not armor then gap("read-error") return end
    if previous and (ped ~= previous.ped or model ~= previous.model or ms - previous.ms > 1000
        or (previous.hp <= 0 and hp > 0)) then gap("continuity") end
    if not previous then
        epoch += 1
        trial, mark, recent = 1, 0, {}
        lastLoss, lastBoneChange, lost = nil, nil, nil
    end

    local bone = readBone(ped)
    local guess = if previous and previous.bone == bone then previous.guess else candidate(ped,bone)
    local source = read("ENTITY::GET_LAST_ENTITY_TO_DAMAGE_ENTITY","h->h",ped)
    local actor = "?"
    if source then
        if source ~= lastActor and native.handle_valid(source) then actorNumber += 1 end
        lastActor = source
        actor = if native.handle_valid(source) then (if source == ped then "self" else "other-" .. actorNumber) else "none"
    end
    local flags = flag(read("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED","h->b",ped))
        .. flag(read("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_VEHICLE","h->b",ped))
        .. flag(read("PED::IS_PED_IN_MELEE_COMBAT","h->b",ped))
        .. flag(read("PED::IS_PED_FALLING","h->b",ped))
        .. flag(read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false))

    local nextCase = vise.input.just_pressed("F7")
    if nextCase then trial = trial % #cases + 1 end
    local marked = nextCase or vise.input.just_pressed("F8")
    if marked then mark += 1 end
    local dh = if previous then hp - previous.hp else 0
    local da = if previous then armor - previous.armor else 0
    local changed = previous and bone ~= previous.bone
    local status = if not previous then "baseline" elseif changed then "changed" else "same"
    if changed then lastBoneChange = ms end
    local event = "sample"
    if not previous then event = "baseline"
    elseif dh < 0 then event = "loss"
    elseif da < 0 then event = if dh > 0 then "mixed" else "armor"
    elseif dh > 0 then event = "gain"
    elseif da > 0 then event = "refill"
    elseif changed then event = "bone"
    elseif flags ~= previous.flags or source ~= previous.source then event = "context"
    elseif marked then event = "mark" end

    if dh < 0 or da < 0 then lastLoss = ms end
    if event ~= "sample" or ms - lastLogged >= 5000 then
        lastLogged = ms
        vise.log(string.format("ACE1 %d %d %d %d %s %s %d %+.0f %.5f %+.5f %s %s %s %s %d %d %s %s",
            ms,frame,epoch,mark,cases[trial],event,hp,dh,armor,da,bone,status,flags,actor,
            if lastBoneChange then ms-lastBoneChange else -1, if previous then ms-previous.ms else 0,
            if marked then "mark" else "-",guess))
    end
    if dh ~= 0 or da ~= 0 or marked then
        table.insert(recent,1,string.format("%6.1fs   %-7s HP %+d   A %+.2f   %s  %s",
            ms/1000,event,dh,da,bone,status))
        recent[4] = nil
    end
    local age = if lastLoss then string.format("%.1fs ago",(ms-lastLoss)/1000) else "none"
    lines = {
        string.format("ACE   /   HIT PROBE     %s   #%d     %.1fs", cases[trial],mark,ms/1000),
        string.format("Health %d     Armor %.2f     Last loss %s",hp,armor,age),
        "Bone   " .. bone .. "   Candidate? " .. guess,
        "Ped  Car  Melee  Fall  InCar    " .. flags .. "    Source " .. actor,
        recent[1] or "Waiting for a change",recent[2] or "",recent[3] or "",
        "F7  Next case       F8  Mark       F9  Hide"
    }
    previous = {ped=ped,model=model,hp=hp,armor=armor,ms=ms,bone=bone,flags=flags,source=source,guess=guess}
end)

vise.on_unload(function() vise.log("ACE-STOP") end)

vise.ui.on_hud(function()
    if not visible then return end
    vise.ui.draw_rect(24,54,470,14+20*#lines,0.025,0.045,0.065,0.87,6)
    vise.ui.draw_rect(24,54,3,14+20*#lines,0.21,0.87,0.77,1,1)
    for i,line in ipairs(lines) do
        local accent = i == 1 or i == 8
        vise.ui.draw_text(37,42+20*i,line,if accent then 0.35 else 0.93,0.95,0.9,1)
    end
    painted = true
end)
