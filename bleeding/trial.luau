-- Build-Trial.ps1 replaces both markers. Default builds contain no HP setter.
local Ledger=(function()
-- INSERT LEDGER
end)()
local writer=nil
-- INSERT OPT-IN

local N=vise.native
local state=Ledger.new()
local wounds={{region=3,open=1,weight=.10},{region=6,open=1,weight=.05}}
local both=Ledger.rate(wounds,{})
local leg=Ledger.rate(wounds,{[3]=true})
local armed,done=false,false
local firstTap=nil
local since=vise.perf.now_ms()
local baseGeneration,previousStatus,lastMission=nil,nil,nil
local mode=writer and "one-point" or "observe"
local function log(text) vise.log("ACE17 "..mode.." "..text) end
local function stop(reason)
    if done then return end
    done=true
    log(string.format("stop=%s active=%d requested=%d verified=%d uncertain=%d carry=%.6f",
        reason,state.active,state.requested,state.confirmed,state.uncertain,state.carry))
end

local function sample()
    if not N.available() then return nil end
    local now=vise.perf.now_ms()
    if N.call("CAMERA::IS_SCREEN_FADED_OUT","->b")
        or N.call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b") then return nil end
    local p=N.call("PLAYER::PLAYER_PED_ID","->h")
    if not N.handle_valid(p) or not N.call("ENTITY::DOES_ENTITY_EXIST","h->b",p) then return nil end
    local gen=vise.gameui.generation()
    if gen==nil then return nil end
    baseGeneration=baseGeneration or gen
    local mission=vise.story.is_mission_active()
    local cut=N.call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")
    local canDamage=N.call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED","h->b",p)
    if type(mission)~="boolean" or type(cut)~="boolean" or type(canDamage)~="boolean" then return nil end
    local s={
        game=N.call("MISC::GET_GAME_TIMER","->i32"),wall=now,actor=p,
        model=N.call("ENTITY::GET_ENTITY_MODEL","h->u64",p),
        hp=N.call("ENTITY::GET_ENTITY_HEALTH","h->i32",p),
        armor=N.call("PED::_GET_PED_TOTAL_ARMOUR","h->f32",p),
        mission=mission,cut=cut,canDamage=canDamage
    }
    if gen~=baseGeneration then s.reset="bridge" end
    if cut then s.hold="cutscene" elseif not canDamage then s.hold="damage-disabled" end
    -- A controlled write experiment is restricted to free play. In observe mode
    -- report the mission label separately, regardless of whether the clock advances.
    if writer and (mission or s.hp<101) then s.reset="outside test conditions" end
    return s
end

local function run()
    if done then return end
    if vise.perf.now_ms()-since>90000 then stop("timeout") return end
    if writer and not armed then
        if not vise.input.just_pressed("F7") then return end
        local now=vise.perf.now_ms()
        if not firstTap or now-firstTap>3000 then
            firstTap=now
            log("first F7 / repeat within 3 seconds")
            return
        end
        armed=true
        log("armed for one point")
    end
    local ok,s=pcall(sample)
    if not ok then log("native failed "..tostring(s)) stop("read failed") return end
    if not s then stop("scene or signal unavailable") return end
    if s.mission~=lastMission then
        log(string.format("mission=%s cutscene=%s damageable=%s",tostring(s.mission),tostring(s.cut),tostring(s.canDamage)))
        lastMission=s.mission
    end
    local prev=state.previous
    -- Keep the one-point comparison isolated from unrelated hits or healing.
    if writer and prev and (s.hp~=prev.hp or s.armor~=prev.armor) then
        stop("baseline changed")
        return
    end
    local nextTime=state.active
    if prev and not s.hold and not prev.hold and s.game>=prev.game and s.game-prev.game<=500 and s.wall-prev.wall<=500 then
        nextTime+=s.game-prev.game
    end
    local rate=if nextTime>=12000 and nextTime<24000 then leg else both
    local initial=true
    local event=state:sample(function()
        if initial then initial=false return s end
        return sample()
    end,rate,writer)
    local status=event.reason or event.status
    if event.status~="sample" and (event.status~="hold" or status~=previousStatus)
        or event.signal and event.signal~="flat" then
        log(string.format("g=%d active=%d hp=%d dh=%d armor=%.5f da=%.5f signal=%s status=%s reason=%s rate=%.6f next=%.6f due=%d carry=%.6f afterHP=%s afterArmor=%s",
            s.game,event.active,s.hp,event.dh or 0,s.armor,event.da or 0,event.signal or "-",event.status,event.reason or "-",
            event.before or 0,event.after or 0,event.requested or 0,state.carry,tostring(event.readHp or "-"),tostring(event.readArmor or "-")))
    end
    previousStatus=status
    if state.ended then stop(status)
    elseif writer and (event.status=="hold" or s.hold or (event.requested or 0)>0) then stop("single attempt")
    elseif event.active>=36000 then stop("complete") end
end

vise.on_tick(function()
    if done then return end
    local ok,err=pcall(run)
    if not ok then stop("fault "..tostring(err)) end
end)
vise.on_unload(function() stop("unload") end)
log(writer and "ready / F7 twice within 3 seconds / free play only" or "ready / no HP writes")
