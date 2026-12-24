-- Synthetic frames only. Stand-in IDs exercise the probe's lookup, never GTA hashes.
local tick,draw,stop
local now,health,armor,tag,key,segment=0,160,10,nil,false,1
local ids={skel_l_forearm=11,skel_r_calf=22,skel_r_hand=33}
local linesDrawn=0
local function nativeCall(name,_,ped,out)
    if name=="PLAYER::PLAYER_PED_ID" then return segment end
    if name=="ENTITY::DOES_ENTITY_EXIST" then return true end
    if name=="ENTITY::GET_ENTITY_MODEL" then return 1 end
    if name=="ENTITY::GET_ENTITY_HEALTH" then return health end
    if name=="PED::_GET_PED_TOTAL_ARMOUR" then return armor end
    if name=="PED::GET_PED_LAST_DAMAGE_BONE" then
        if not tag then return false end
        buffer.writeu32(out,0,tag)
        return true
    end
    if name=="PED::GET_PED_BONE_INDEX" then return 1 end
    if name=="MISC::GET_GAME_TIMER" then return now end
    if name=="ENTITY::GET_ENTITY_COORDS" or name=="ENTITY::GET_ENTITY_VELOCITY" then return 0,0,0 end
    if name=="ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND" or name=="ENTITY::GET_LAST_ENTITY_TO_DAMAGE_ENTITY" then return 0 end
    assert(not string.find(name,"SET_") and not string.find(name,"APPLY_"))
    return false
end
local vise={
    log=print,joaat=function(s) return ids[s] or 90 end,
    on_tick=function(f)tick=f end,on_unload=function(f)stop=f end,
    native={available=function()return true end,handle_valid=function(id)return id>0 end,call=nativeCall},
    perf={now_ms=function()return now end},
    input={just_pressed=function(k)return k=="F8" and key end},
    ui={on_hud=function(f)draw=f end,draw_rect=function()end,draw_text=function(_,_,s)
        assert(not s:lower():match("bone") and not s:match("arm") and not s:match("leg") and not s:match("skel_"))
        linesDrawn+=1
    end}
}
-- INSERT PROBE
local function sample(mark)
    key=mark==true now+=25 tick() draw()
end
local function attempt(id,hp,vest)
    sample(true)
    for _=1,7 do sample() end
    tag=id health-=hp armor-=vest sample()
    for _=1,7 do sample() end
    sample(true)
end
sample()
attempt(11,6,0)
attempt(22,7,0)
attempt(22,8,0)
attempt(33,0,10)
sample(true)
segment=2
sample()
stop()
assert(linesDrawn>0)
