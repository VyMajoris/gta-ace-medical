-- Luau CLI only. Exercise the assembled script with synthetic host responses.
local function test(config)
    local wall,game,hp,armor,writes=0,0,130,75,0
    local tick,unload,press,finished
    local function nativeCall(name)
        if name=="PLAYER::PLAYER_PED_ID" then return 1 end
        if name=="ENTITY::DOES_ENTITY_EXIST" then return true end
        if name=="ENTITY::GET_ENTITY_HEALTH" then return hp end
        if name=="ENTITY::GET_ENTITY_MODEL" then return 3 end
        if name=="PED::_GET_PED_TOTAL_ARMOUR" then return armor end
        if name=="MISC::GET_GAME_TIMER" then return game end
        if name=="ENTITY::GET_ENTITY_CAN_BE_DAMAGED" then return not config.protected end
        if name=="ANIMSCENE::_IS_CUTSCENE_PLAYING" or name=="CAMERA::IS_SCREEN_FADED_OUT"
            or name=="STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" then return false end
        error("unexpected native "..name)
    end
    local function require(lib)
        assert(lib=="vise_helpers")
        return {set_entity_health=function(actor,target,respect)
            assert(actor==1 and target==hp-1 and respect and hp>=102)
            writes+=1
            hp=target
            if config.overlap then armor-=2 end
            return true
        end}
    end
    local vise={
        native={available=function()return true end,handle_valid=function(p)return p==1 end,call=nativeCall},
        gameui={generation=function()return 1 end},perf={now_ms=function()return wall end},
        story={is_mission_active=function()return config.mission==true end},
        input={just_pressed=function(k)return k=="F7" and press end},
        on_tick=function(f)tick=f end,on_unload=function(f)unload=f end,
        log=function(msg)
            if string.find(msg,"stop=") then assert(not finished) finished=msg end
        end
    }
    do
-- INSERT TRIAL
    end
    for i=1,1700 do
        press=not config.idle and (i==2 or (not config.single and
            (if config.late then i==124 else i==5 or i==100 or i==110)))
        wall+=25
        if i==45 and config.hit then hp-=20 end
        if i==25 and config.heal then hp+=32 end
        if i==15 and config.armorChange then armor-=5 end
        if i==6 and config.pause then wall+=3000 else game+=25 end
        tick()
    end
    unload()
    assert(finished and finished:find(config.stop,1,true),finished or "no end")
    assert(writes==config.count)
end
if --[[MODE]] false then
    test({idle=true,count=0,stop="stop=unload"})
    test({single=true,count=0,stop="stop=unload"})
    test({late=true,count=0,stop="stop=unload"})
    test({mission=true,count=0,stop="outside test conditions"})
    test({protected=true,count=0,stop="single attempt"})
    test({pause=true,count=0,stop="single attempt"})
    test({hit=true,count=0,stop="baseline changed"})
    test({heal=true,count=0,stop="baseline changed"})
    test({armorChange=true,count=0,stop="baseline changed"})
    test({count=1,stop="requested=1 verified=1 uncertain=0"})
    test({overlap=true,count=1,stop="requested=1 verified=0 uncertain=1"})
    print("PASS one-point adapter, trigger, protection, pause and readback")
else
    test({count=0,stop="requested=35 verified=0 uncertain=0"})
    test({pause=true,mission=true,count=0,stop="requested=35 verified=0 uncertain=0"})
    print("PASS no-write adapter, including mission with a gap")
end
