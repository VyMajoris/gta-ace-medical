-- Isolated manual recovery experiment for the 180 HP / 150 armor case.
-- One real write at most. Does not change recharge or actively restore HP.
local helper = require("vise_helpers")
local N = vise.native
local now = vise.perf.now_ms
local start = now()
local tap, baseline, prev, origin
local done, attempted, frame = false, false, 0
local function log(msg) vise.log("ACE17 recovery " .. msg) end
local function stop(reason)
    if done then return end
    done = true
    log("stop=" .. reason .. " attempted=" .. tostring(attempted))
end

local function read()
    if not N.available() or N.call("CAMERA::IS_SCREEN_FADED_OUT","->b") ~= false
        or N.call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b") ~= false
        or vise.story.is_mission_active() ~= false
        or N.call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b") ~= false then return nil end
    local ped = N.call("PLAYER::PLAYER_PED_ID","->h")
    local gen = vise.gameui.generation()
    if not gen or not N.handle_valid(ped)
        or N.call("ENTITY::DOES_ENTITY_EXIST","h->b",ped) ~= true
        or N.call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED","h->b",ped) ~= true then return nil end
    local s = {
        actor=ped, gen=gen, model=N.call("ENTITY::GET_ENTITY_MODEL","h->u64",ped),
        max=N.call("ENTITY::GET_ENTITY_MAX_HEALTH","h,b->i32",ped,false),
        armor=N.call("PED::_GET_PED_TOTAL_ARMOUR","h->f32",ped),
        game=N.call("MISC::GET_GAME_TIMER","->i32"), wall=now(), frame=frame,
        hp=N.call("ENTITY::GET_ENTITY_HEALTH","h->i32",ped)
    }
    if not s.model or not s.game or not s.max or s.max < 180 or s.armor ~= 150
        or not s.hp or s.hp <= 0 then return nil end
    if baseline and (s.actor ~= baseline.actor or s.model ~= baseline.model
        or s.gen ~= baseline.gen or s.max ~= baseline.max) then return nil end
    return s
end

local function tick()
    if done then return end
    if not baseline then
        if now()-start > 180000 then stop("timeout") return end
        if not vise.input.just_pressed("F7") then return end
        local t = now()
        if not tap or t-tap > 3000 then tap=t log("first F7") return end
        local s = read()
        if not s or s.hp ~= 180 then stop("baseline unavailable") return end
        baseline, prev = s, s
        log(string.format("control hp=%d max=%d armor=%g game=%d wall=%.3f",s.hp,s.max,s.armor,s.game,s.wall))
        return
    end
    frame += 1
    local s = read()
    if not s then stop("scene, armor or signal changed") return end
    local dg, dw = s.game-prev.game, s.wall-prev.wall
    if dg <= 0 or dg > 150 or dw <= 0 or dw > 150 then stop("clock gap") return end
    if not attempted then
        if s.hp ~= 180 then stop("control changed") return end
        prev = s
        if s.game-baseline.game < 3000 then return end
        local pre = read()
        if not pre or pre.hp ~= 180 or pre.game ~= s.game or pre.wall-s.wall > 30 then
            stop("precheck") return
        end
        attempted = true
        local accepted = helper.set_entity_health(pre.actor,176,true,false)
        local post = read()
        if accepted ~= true or not post or post.hp ~= 176 or post.game ~= pre.game
            or post.wall-pre.wall > 100 then stop("unverified write") return end
        origin, prev = post, post
        log(string.format("verified hp=%d armor=%g game=%d wall=%.3f controlMs=%d frame=%d",
            post.hp,post.armor,post.game,post.wall,post.game-baseline.game,frame))
        return
    end
    local elapsed = s.game-origin.game
    if s.hp ~= prev.hp then
        log(string.format("change %d->%d gameMs=(%d,%d] wallMs=(%.3f,%.3f] frames=%d armor=%g",
            prev.hp,s.hp,prev.game-origin.game,elapsed,prev.wall-origin.wall,
            s.wall-origin.wall,frame-origin.frame,s.armor))
        if s.hp < prev.hp or s.hp > 180 then stop("other HP change") return end
    end
    prev = s
    if elapsed >= 30000 then
        log(string.format("end hp=%d armor=%g gameMs=%d wallMs=%.3f frames=%d",
            s.hp,s.armor,elapsed,s.wall-origin.wall,frame-origin.frame))
        stop("complete")
    end
end
vise.on_tick(function()
    if done then return end
    local ok,err = pcall(tick)
    if not ok then stop("fault " .. tostring(err)) end
end)
vise.on_unload(function() stop("unload") end)
log("ready / F7 twice within 3 seconds / 3s control / 180 to 176 / 30s observe")
