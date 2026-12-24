-- THROWAWAY / offline VISE 0.9.8, LMB 0.8.1, title 1.0.2.1
-- Can a change of last damage bone and context identify a fresh hit?
-- Observe only. Never clear damage flags, modify the player or touch a save.
local native = vise.native
local mark, epoch, frame = 0, 0, 0
local visible, painted, announced = true, false, false
local lastActor, actorNumber = nil, 0
local previous, lost, lastBoneChange, lastLogged
local lines = {"Waiting for protagonist"}

local errors = {}
local start = vise.perf.now_ms()

-- Some LMB display paths do not invoke on_hud. Give F8 visible feedback
-- through the bundled sprite renderer without opening a focusable menu.
local hasKit,kit=pcall(require,"ui_kit_draw")
local noticeUntil,notice,shown=10000,"F8   Begin blind observation",false
local function showMarker(ms)
    if not visible or painted or not hasKit or ms>noticeUntil then return end
    kit.begin_frame()
    if kit.backend()=="game" then
        local x=(kit.width()-370)/2
        kit.rect(x,60,370,44,{11,19,26,.96})
        kit.text(notice,x+14,70,{size=21,face="bold",color={100,231,200,1},max_width=344,capline=true})
        if not shown and kit.count()>1 then
            shown=true
            vise.log("ACE-HUD sprite marker active")
        end
    end
    kit.end_frame()
end

local function read(name, sig, ...)
    local ok, value, y, z = pcall(native.call, name, sig, ...)
    if ok then return value, y, z end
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

local function number(n, fmt)
    if n == nil then return "?" end
    return string.format(fmt or "%.3f", n)
end

-- Compare samples only within one continuous stretch and the same vehicle.
-- The triggers below control log density. They never classify an injury.
local burstUntil = 0
local function motion(ped, inCar, falling, ms)
    local p = previous and previous.motion
    local m = {clock=read("MISC::GET_GAME_TIMER","->i32")}
    local _, _, vz = read("ENTITY::GET_ENTITY_VELOCITY","h,i32->v3",ped,-1)
    local _, _, z = read("ENTITY::GET_ENTITY_COORDS","h,b->v3",ped,true)
    m.vz, m.z = vz, z
    m.height = read("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND","h,b->f32",ped,false)
    local air = read("ENTITY::IS_ENTITY_IN_AIR","h->b",ped)
    local rag = read("PED::IS_PED_RAGDOLL","h->b",ped)
    local land = read("PED::IS_PED_LANDING","h->b",ped)
    local touch = read("ENTITY::HAS_ENTITY_COLLIDED_WITH_ANYTHING","h->b",ped)
    local dt = p and m.clock and p.clock and m.clock - p.clock
    if dt and dt >= 0 and dt <= 250 and ms - previous.ms <= 250 then
        m.dt = dt
    else
        p = nil
    end
    local cues = {}
    if inCar then
        local v = read("PED::GET_VEHICLE_PED_IS_USING","h,b->h",ped,false)
        if v and native.handle_valid(v) and read("ENTITY::DOES_ENTITY_EXIST","h->b",v) then
            m.vehicle = v
            m.speed = read("ENTITY::GET_ENTITY_SPEED","h->f32",v)
            m.body = read("VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",v)
            m.contact = read("ENTITY::HAS_ENTITY_COLLIDED_WITH_ANYTHING","h->b",v)
            if p and p.vehicle == v then
                if m.contact and p.contact == false then table.insert(cues,"contact") end
                m.before = p.speed
                if m.speed and p.speed then
                    local drop = p.speed - m.speed
                    if dt > 0 then m.decel = drop * 1000 / dt end
                    if drop >= 2 then table.insert(cues,"slowdown") end
                end
                if m.body and p.body then
                    m.db = m.body - p.body
                    if m.db <= -0.001 then table.insert(cues,"body-loss") end
                end
            end
        end
    end
    m.bits = flag(m.contact)..flag(touch)..flag(air)..flag(rag)..flag(land)
    -- Measure vertical displacement from a local peak, not altitude above sea level.
    -- Retain the maximum and fastest descent briefly after touchdown.
    if inCar == false then
        m.flight = air or falling or (vz and vz < -2) or false
        if m.flight and p and not p.flight then table.insert(cues,"air-start") end
        if p and p.flight and not m.flight then table.insert(cues,"air-end") end
        if p and rag and p.rag == false then table.insert(cues,"ragdoll") end
        if p and land and p.land == false then table.insert(cues,"landing") end
        local ongoing = p and p.peak and (p.flight or (not m.flight and ms <= p.untilMs))
        if ongoing or (m.flight and z) then
            m.untilMs = if m.flight then ms+2000 else p.untilMs
            m.peak = if ongoing then p.peak else math.max(z, if p and p.onFoot and p.z then p.z else z)
            if m.flight and z then m.peak = math.max(m.peak,z) end
            m.drop = if ongoing then p.drop else 0
            m.fast = if ongoing then p.fast else nil
            if m.flight or (p and p.flight) then
                if z then m.drop = math.max(m.drop,m.peak-z) end
                if vz then m.fast = math.min(m.fast or 0,vz) end
            end
        end
    end
    m.onFoot, m.rag, m.land = inCar == false, rag, land
    m.cue = if #cues > 0 then table.concat(cues,"+") else "-"
    m.edge = p and (m.bits ~= p.bits or p.vehicle ~= m.vehicle or (m.db and math.abs(m.db) > 0.00001))
    if m.cue ~= "-" then burstUntil = ms + 750 end
    m.interval = if ms < burstUntil or m.flight then 35
        elseif inCar and (not m.speed or m.speed > 0.1) then 150
        elseif inCar or rag or m.peak then 500 else 5000
    return m
end

local function gap(reason)
    if previous and mark%2==1 then
        notice="Interrupted   /   Start again"
        noticeUntil=vise.perf.now_ms()-start+6000
    end
    if lost ~= reason then vise.log("ACE-GAP " .. reason .. " frame=" .. frame) end
    previous, lost = nil, reason
    burstUntil = 0
    lines = {"Waiting / " .. reason}
end

vise.log("ACE-START v3 | blind | F8 begin/end | F9 HUD")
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
        mark = 0
        lastBoneChange, lost = nil, nil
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
    local falling = read("PED::IS_PED_FALLING","h->b",ped)
    local inCar = read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)
    local m = motion(ped,inCar,falling,ms)
    local flags = flag(read("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED","h->b",ped))
        .. flag(read("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_VEHICLE","h->b",ped))
        .. flag(read("PED::IS_PED_IN_MELEE_COMBAT","h->b",ped))
        .. flag(falling) .. flag(inCar)

    local marked = vise.input.just_pressed("F8")
    if marked then
        mark += 1
        notice=string.format("S%d  /  %s %d",epoch,if mark%2==1 then "Recording" else "Completed",math.ceil(mark/2))
        noticeUntil=ms+2800
    end
    if hasKit then
        local ok=pcall(showMarker,ms)
        if not ok then hasKit=false vise.log("ACE-DISPLAY marker unavailable") end
    end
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
    elseif marked then event = "mark"
    elseif m.cue ~= "-" or m.edge then event = "motion" end

    if event ~= "sample" or marked or ms - lastLogged >= (if mark%2==1 then 35 else m.interval) then
        lastLogged = ms
        local physics = table.concat({"P2",m.bits,m.cue,number(m.dt,"%d"),number(m.before),
            number(m.speed),number(m.decel),number(m.body,"%.6f"),number(m.db,"%.6f"),
            number(m.vz),number(m.height),number(m.drop),number(m.fast)}, " ")
        vise.log(string.format("ACE1 %d %d %d %d %s %s %d %+.0f %.5f %+.5f %s %s %s %s %d %d %s %s %s",
            ms,frame,epoch,mark,"blind",event,hp,dh,armor,da,bone,status,flags,actor,
            if lastBoneChange then ms-lastBoneChange else -1, if previous then ms-previous.ms else 0,
            if marked then "mark" else "-",guess,physics))
    end
    -- A visible case label or recent bone can bias the independent observation.
    local active = mark%2 == 1
    lines = {
        string.format("ACE 3    /    BLIND     S%d    %s %d",epoch,
            if active then "Recording" else "Completed",math.ceil(mark/2)),
        string.format("Health %d     Armor %.2f     %.1fs",hp,armor,ms/1000),
        if active then "F8  End observation     F9  Hide" else "F8  Begin observation     F9  Hide"
    }
    previous = {ped=ped,model=model,hp=hp,armor=armor,ms=ms,bone=bone,flags=flags,source=source,guess=guess,motion=m}
end)

vise.on_unload(function() vise.log("ACE-STOP") end)

vise.ui.on_hud(function()
    if not visible then return end
    vise.ui.draw_rect(24,54,470,14+20*#lines,0.025,0.045,0.065,0.87,6)
    vise.ui.draw_rect(24,54,3,14+20*#lines,0.21,0.87,0.77,1,1)
    for i,line in ipairs(lines) do
        local accent = i == 1 or i == #lines
        vise.ui.draw_text(37,42+20*i,line,if accent then 0.35 else 0.93,0.95,0.9,1)
    end
    painted = true
end)
