-- Assemble with Test-Replay.ps1, never install as a game script.
do
local wall,gameclock=0,0
local callbacks,events,held,lastKeys={},{},{},{}
local state={actor=1,hp=170,bridge=1,fade=false,sw=false}
local function down(k) return held[k]==true end
local function pressed(k) return down(k) and not lastKeys[k] end
local currentResult
local vise={
 input={is_down=down,just_pressed=pressed,pad_is_down=function(k)return down("pad"..k) end,pad_just_pressed=function(k)return pressed("pad"..k) end,pad_type=function()return "xbox" end},
 log=function(x)
    if string.find(x," fault") or string.find(x,"replay FAIL") then print(x) end
    if string.find(x,"replay PASS") then currentResult="PASS" end
 end,perf={now_ms=function()return wall end},
 events={emit=function(k,p) if events[k] then events[k](p) end end,on=function(k,f)events[k]=f end},
 on_tick=function(f) callbacks.tick=f end,on_unload=function(f) table.insert(callbacks,f) end,
 native={available=function()return true end,handle_valid=function()return true end,call=function(name)
 if name=="MISC::GET_GAME_TIMER" then return gameclock
 elseif name=="PLAYER::PLAYER_PED_ID" then return state.actor
 elseif name=="ENTITY::GET_ENTITY_HEALTH" then return state.hp
 elseif name=="ENTITY::GET_ENTITY_MODEL" then return "model"
 elseif name=="ENTITY::DOES_ENTITY_EXIST" then return true
 elseif name=="ENTITY::GET_ENTITY_SPEED" then return 0
 elseif name=="CAMERA::IS_SCREEN_FADED_OUT" then return state.fade
 elseif name=="STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" then return state.sw
 else return false end end},
 gameui={generation=function()return state.bridge end}
}
local factories,mods={},{}
local function require(name) if not mods[name] then mods[name]=factories[name]() end return mods[name] end
-- INSERT KIT
require("ui_kit_draw").use("record")
require("ui_kit_draw").backend=function()return "game" end
local fake=state
-- INSERT PANEL
local function frame(delta,k,wait)
 lastKeys=held held=k or {} gameclock+=delta wall+=wait or delta callbacks.tick() assert(not locked,"panel fault")
end
local function button(k) frame(25,{[k]=true}) frame(25) end
-- INSERT SCENARIO
end
