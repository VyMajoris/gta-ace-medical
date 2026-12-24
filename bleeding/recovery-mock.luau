-- Synthetic host. Insert the actual recovery probe before running with Luau.
local function test(mode,expected,count)
    local wall,game,hp,armor,ped,writes = 0,0,180,150,1,0
    local press,tick,unload,at
    local events = {}
    local function native(name)
        if name=="PLAYER::PLAYER_PED_ID" then return ped end
        if name=="ENTITY::GET_ENTITY_MODEL" then return 100 end
        if name=="ENTITY::GET_ENTITY_HEALTH" then return hp end
        if name=="ENTITY::GET_ENTITY_MAX_HEALTH" then return 220 end
        if name=="PED::_GET_PED_TOTAL_ARMOUR" then return armor end
        if name=="MISC::GET_GAME_TIMER" then return game end
        if name=="ENTITY::DOES_ENTITY_EXIST" or name=="ENTITY::GET_ENTITY_CAN_BE_DAMAGED" then return true end
        if name=="CAMERA::IS_SCREEN_FADED_OUT" or name=="ANIMSCENE::_IS_CUTSCENE_PLAYING"
            or name=="STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" then return false end
        error(name)
    end
    local function require(lib)
        assert(lib=="vise_helpers")
        return {set_entity_health=function(p,target,respect,other)
            writes+=1
            assert(target==176 and hp==180 and armor==150 and p==1 and respect and not other and game==3200)
            at=game
            if mode~="refused" then hp=target end
            return mode~="refused"
        end}
    end
    local vise={
        native={available=function()return true end,handle_valid=function()return true end,call=native},
        story={is_mission_active=function()return mode=="mission" end},
        gameui={generation=function()return 1 end},perf={now_ms=function()return wall end},
        input={just_pressed=function(k)return k=="F7" and press end},
        log=function(msg)table.insert(events,msg)end,
        on_tick=function(f)tick=f end,on_unload=function(f)unload=f end
    }
    do
-- INSERT RECOVERY
    end
    for i=1,1500 do
        wall+=25 game+=25
        press=i==1 or (mode~="single" and (i==8 or i==680 or i==692))
        if i==20 then
            if mode=="hit" then hp-=1 elseif mode=="armor" then armor=0
            elseif mode=="switch" then ped=2 elseif mode=="gap" then wall+=200 end
        end
        if at then
            local t=game-at
            if mode=="steps" then hp=176+math.min(4,math.floor(t/570)) end
            if mode=="snap" and t>=570 then hp=180 end
            if mode=="replay" then
                hp=176
                for _,ms in {2236,9465,11645,12156} do
                    if t>=ms then hp+=1 end
                end
            end
            if mode=="interference" and t==200 then hp=171 end
        end
        tick()
    end
    unload()
    local log=table.concat(events,"\n")
    assert(writes==count and log:find("stop="..expected,1,true),mode.." "..log)
    if mode=="steps" then assert(log:find("176->177 gameMs=(550,575]",1,true) and log:find("179->180",1,true)) end
    if mode=="snap" then assert(log:find("176->180 gameMs=(550,575]",1,true)) end
    if mode=="flat" then assert(log:find("end hp=176",1,true)) end
    if mode=="replay" then
        assert(log:find("179->180 gameMs=(12150,12175]",1,true))
        assert(log:find("end hp=180 armor=150 gameMs=30000",1,true))
    end
end
test("single","unload",0)
test("mission","baseline unavailable",0)
test("hit","control changed",0)
test("armor","scene",0)
test("switch","scene",0)
test("gap","clock gap",0)
test("refused","unverified write",1)
test("interference","other HP change",1)
for _,mode in {"steps","snap","flat","replay"} do test(mode,"complete",1) end
print("PASS recovery controls, interference, one attempt, stepped, abrupt and absent recovery")
