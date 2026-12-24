-- THROWAWAY BODY MAP / VISE 0.9.8 / offline 1.0.2.1
-- Can a focused screen treat simulated injuries and yield input safely?
-- Only the UI kit draws and captures input. No HP, inventory or save writes.
local KEY, PAD = "K", {"LB","DPAD_DOWN"} -- M is also View in the trial profile
local BACK = "BACK" -- Backspace. ESC is the host menu.
local UI = require("ui_kit")
local game = require("ui_kit_game")
local D, I, N, raw = UI.draw, UI.input, vise.native, vise.input
local fmt = string.format
local screen = {}
local regions = {"Head","Torso","Left arm","Right arm","Left leg","Right leg"}
local short = {"Head","Torso","L arm","R arm","L leg","R leg"}
local categories = {"Dressings","Procedures","Medication"}
local choices = {{1,2,3,4},{5,6,7},{8,9}}
local names = {"Field","Packing","Elastic","Hemostatic","Tourniquet","Remove","Stitch","Morphine","Epinephrine"}
local coverage = {[3]={1,1,1.5,.5},[6]={.6,.6,1.6,.4}}
local risk = {[3]={70,100,100,50},[6]={40,80,80,50}}
local timing = {[3]={{100,500},{800,2000},{80,200},{800,2000}},[6]={{200,1000},{600,1000},{60,100},{600,1000}}}
local s, job, prompt, history, previous, reason, actor, generation
local region, tab, row, tickTime, release, sample, nextCheck = 3,1,1,0,false,0,0
local moving,armed,locked,blocked = false,false,false,false
local function trace(event)
    vise.log(fmt("ACE20 g=%d t=%.3f hp=%d target=%d tab=%d row=%d %s",tickTime,s and s.t or 0,s and s.hp or 0,region,tab,row,event))
end
local function record(msg)
    table.insert(s.log,1,fmt("%03d  %s",math.floor(s.t),msg))
    if history and history>1 then history+=1 end
    trace(msg)
end
local function reset(delayed)
    region,tab,row,history,prompt,job=3,1,1,nil,nil,nil
    s={t=0,hp=160,owed=0,second=1,stock={4,4,4,4,2,0,1,2,2},log={},meds={},
       open={[3]=1,[6]=1},tq={},stitched={},covers={},pain={[3]=80,[6]=60}}
    if delayed then s.stock[5]=1 s.tq[3]=0 end
    record("R leg crush / inferred")
    record("L arm velocity wound")
    if delayed then record("L arm tourniquet fitted") end
    sample=0
end
local function rate()
    return ((s.tq[3] and 0 or s.open[3]*2)+(s.tq[6] and 0 or s.open[6]))*5/12
end
local function effects()
    local relief,epi=0,false
    for _,m in ipairs(s.meds) do
        if m.start then
            local a=s.t-m.start
            if m.id==8 then relief=math.max(relief,80*math.min(1,(a/30)^2)*(1-a/1800))
            elseif a>=10 and a<120 then epi=true end
        end
    end
    return relief,epi
end
local function plan(id)
    local n=s.open[region] or 0
    if s.hp<=0 then return "Reset with F6" end
    if id~=6 and s.stock[id]<=0 then return "Out of stock" end
    if id<=4 then
        if n<=0 then return "No open wound" end
        local cap=coverage[region][id]
        local amt=math.min(cap,n)
        return nil,4+8*(.666+.334*amt/cap),amt
    elseif id==5 then
        if s.tq[region] then return "Already fitted" end
        if n<=0 then return "Needs a bleeding limb" end
        return nil,7
    elseif id==6 then
        if not s.tq[region] then return "No tourniquet here" end
        return nil,7
    elseif id==7 then
        if n>0 then return "Dress open wound first" end
        if not s.open[region] or s.stitched[region] then return "Nothing to stitch" end
    elseif region<3 then return "Choose a limb" end
    return nil,5
end
local function cancel(why)
    if not job then return end
    local id,r=job.id,job.r
    job=nil
    if id~=6 then s.stock[id]+=1 end
    record(short[r].." "..names[id]..(id==6 and " still fitted" or " refund / "..s.stock[id].." left"))
    trace("cancel "..why)
end
local function begin(confirmed)
    if job or blocked then return end
    local id=choices[tab][row]
    local why,seconds,amt=plan(id)
    if why or moving or armed then trace("disabled "..(why or "not stationary")) return end
    if id>=8 and not confirmed then
        local repeated=false
        for _,m in ipairs(s.meds) do if m.id==id then repeated=true end end
        if repeated or s.tq[region] then
            prompt={delay=s.tq[region]~=nil,again=repeated,yes=false}
            trace(fmt("warning back delay=%s repeat=%s",tostring(prompt.delay),tostring(repeated)))
            return
        end
    end
    if id~=6 then s.stock[id]-=1 end
    job={id=id,r=region,finish=s.t+seconds,duration=seconds,amount=amt}
    record(short[region].." "..names[id]..(id==6 and " removing" or " held / "..s.stock[id].." free"))
end
local function complete()
    local j=job
    local r,id=j.r,j.id
    if r~=region or (id==7 and s.open[r]>0) then cancel("target changed") return end
    job=nil
    local result=" used 1"
    if id<=4 then
        s.open[r]=math.max(0,s.open[r]-j.amount)
        local range=timing[r][id]
        local due=math.random(1,100)<=risk[r][id] and s.t+math.random(range[1],range[2]) or nil
        table.insert(s.covers,{r=r,amount=j.amount,due=due,risk=risk[r][id]})
    elseif id==5 then s.tq[r]=s.t result=" fitted"
    elseif id==6 then
        s.tq[r]=nil s.stock[5]+=1 result=" TQ back"
        for _,m in ipairs(s.meds) do
            if m.r==r and not m.start then m.start=s.t record(names[m.id].." released") end
        end
    elseif id==7 then
        s.stitched[r]=true s.stock[7]+=1 result=" kit back"
        for _,c in ipairs(s.covers) do if c.r==r then c.due=nil end end
    else
        local med={id=id,r=r}
        if not s.tq[r] then med.start=s.t else result=" used 1" end
        table.insert(s.meds,med)
    end
    if rate()==0 then s.owed=0 end
    record(short[r].." "..names[id]..result.." / "..s.stock[id==6 and 5 or id].." left")
    if id>=8 and s.tq[r] then record(short[r].." "..names[id].." delayed") end
end
local function advance(dt)
    local stop=s.t+dt
    while s.hp>0 and s.t<stop do
        local t=math.min(stop,s.second,job and job.finish or math.huge)
        for _,c in ipairs(s.covers) do if c.due then t=math.min(t,c.due) end end
        s.owed+=rate()*(t-s.t)
        for r,p in pairs(s.pain) do
            s.pain[r]=math.clamp(math.max(p-(t-s.t)/9,s.tq[r] and (t-s.tq[r]-120)/10 or 0),0,100)
        end
        s.t=t
        if t==s.second or (job and t==job.finish) then
            local cost=math.floor(s.owed+1e-8)
            s.hp=math.max(0,s.hp-cost) s.owed=math.max(0,s.owed-cost)
            if t==s.second then s.second+=1 end
            if s.hp==0 then cancel("zero HP") prompt=nil record("Trial over / F6") return end
        end
        for _,c in ipairs(s.covers) do
            if c.due==t then
                c.due=nil s.open[c.r]+=c.amount
                record(short[c.r].." reopened")
                if job and job.id==7 and job.r==c.r then cancel("reopened") end
            end
        end
        if job and job.finish==t then complete() end
        for i=#s.meds,1,-1 do
            local m=s.meds[i]
            if m.start and t-m.start>=(m.id==8 and 1800 or 120) then
                record(names[m.id].." expired") table.remove(s.meds,i)
            end
        end
    end
end

-- The game backend has a shared sprite budget. Draw essential text before optional history.
local ink={237,244,242,1}
local faint={162,184,192,1}
local mint={93,230,194,1}
local red={255,119,104,1}
local amber={255,198,97,1}
local charcoal={11,19,26,.98}
local panel={21,34,44,1}
local line={48,67,77,1}
local active={27,78,77,1}
local function state(r)
    if s.tq[r] then return "TQ",amber end
    if not s.open[r] then return "",{100,128,143,1} end
    if s.stitched[r] then return "Stitched",mint end
    if s.open[r]>0 then return "Bleed",red end
    return "Dressed",mint
end
local function medLabel(m)
    if not m.start then return "delayed" end
    local a=s.t-m.start
    if a<(m.id==8 and 30 or 10) then return "starting" end
    if a>(m.id==8 and 1500 or 105) then return "fading" end
    return "active"
end
local function band(p)
    return p>=75 and "Severe" or p>=50 and "High" or p>=25 and "Moderate" or p>0 and "Mild" or "No"
end
local lastPicture
local function draw()
    local scale=math.min(1,(UI.width()-48)/1536)
    local x0=(UI.width()-1536*scale)/2
    local y0=(1080-970*scale)/2
    local function box(x,y,w,h,c) D.rect(x0+scale*x,y0+scale*y,w*scale,h*scale,c) end
    local function txt(x,y,v,c,size,w,b)
        D.text(v,x0+x*scale,y0+y*scale,{capline=true,face=b and "bold" or "plain",color=c,size=size*scale,max_width=w*scale})
    end
    local pad=I.device()=="pad"
    box(0,0,1536,970,charcoal)
    box(29,39,38,12,mint) box(42,26,12,38,mint)
    txt(88,30,screen.replaying and "FIELD CARE / REPLAY" or "FIELD CARE   /   SIM",ink,38,447,true)
    txt(602,34,fmt("%d HP",s.hp),ink,33,153,true)
    box(765,38,292,15,line)
    if s.hp>0 then box(765,38,292*s.hp/220,15,s.hp>50 and mint or red) end
    txt(1088,34,rate()==0 and "Stable" or fmt("-%.2f/s",rate()),rate()>0 and red or mint,30,206)
    txt(1330,34,fmt("%03ds",math.floor(s.t)),faint,30,158)
    if history then
        box(28,95,1480,774,panel)
        txt(60,132,fmt("HISTORY    %d / %d",history,#s.log),mint,32,850,true)
        for k=0,6 do
            local msg=s.log[history+k]
            if not msg or D.count()>310 then break end
            txt(65,215+85*k,msg,ink,32,1320)
        end
        txt(60,905,pad and "Up / Down    B Back" or "Up / Down    Backspace",mint,30,1000)
        return
    end
    box(28,96,652,540,panel) box(28,651,652,234,panel)
    box(698,96,810,242,panel) box(698,352,810,533,panel)
    local picture=D.picture("ace_body_regions.png","ace20_body_regions")
    if picture then
        lastPicture=picture.key
        for i=1,6 do
            local _,col=state(i)
            local u,v=((i-1)%3)*.25,math.floor((i-1)/3)*.4375
            D.image(picture,x0+scale*208,y0+scale*112,scale*292,scale*511,col,{u,v,u+.25,v+.4375})
        end
    else
        txt(248,202,"Front view",faint,28,220)
        for i,xy in ipairs({{334,250,40,44},{302,297,104,108},{269,302,29,117},
            {410,302,29,117},{360,408,45,159},{303,408,45,159}}) do
            local _,col=state(i)
            box(xy[1],xy[2],xy[3],xy[4],col)
        end
    end
    for i,p in ipairs({{508,141},{52,209},{508,302},{52,302},{508,493},{52,493}}) do
        local st,col=state(i)
        if i==region then box(p[1]-10,p[2]-10,164,82,active) box(p[1]-14,p[2]-10,5,82,mint) end
        txt(p[1],p[2],short[i],i==region and mint or ink,28,173,true)
        if st~="" then txt(p[1],p[2]+36,st,col,25,173) end
    end
    local relief,epi=effects()
    local impaired={}
    if s.pain[3]-relief>=50 then table.insert(impaired,"Aim sway") end
    if s.pain[6]-relief>=50 then table.insert(impaired,"No sprint") end
    local impair=epi and "Function restored" or table.concat(impaired," / ")
    txt(728,121,regions[region],mint,40,345,true)
    txt(1100,128,band((s.pain[region] or 0)-relief).." pain",ink,28,365)
    local wound=region==3 and "Velocity" or region==6 and "Crush *" or "Healthy"
    if s.open[region] then wound..=fmt("   %.1f open",s.open[region]) end
    txt(728,182,wound,ink,30,390)
    txt(1120,182,impair,amber,25,364)
    local statuses={}
    for _,m in ipairs(s.meds) do
        local label=(m.id==8 and "Morph " or "Epi ")..medLabel(m)
        if not m.start then label..=" "..short[m.r] end
        if not table.find(statuses,label) then table.insert(statuses,label) end
    end
    local care={}
    if s.tq[region] then table.insert(care,"Bleed suppressed") end
    if s.open[region] and s.open[region]<1 then
        local chance=0
        for _,c in ipairs(s.covers) do if c.r==region and c.amount>0 then chance=math.max(chance,c.risk) end end
        table.insert(care,s.stitched[region] and "Stitched" or fmt("%.1f dressed / %d%% risk",1-s.open[region],chance))
    end
    if #care>0 then txt(728,232,table.concat(care," / "),s.tq[region] and amber or mint,24,730) end
    if #statuses>0 then
        local label=table.concat(statuses," / ")
        if #label>50 then label=table.concat({statuses[1],statuses[2]}," / ").." +"..(#statuses-2) end
        txt(728,280,label,mint,24,733)
    end
    local id=choices[tab][row]
    local why,seconds,amt=plan(id)
    if prompt then
        txt(730,391,names[id].." / "..short[region],amber,36,725,true)
        if prompt.delay then txt(730,483,"Delayed until TQ removal",ink,30,725) end
        if prompt.again then txt(730,548,"Repeat / no stacking",amber,30,725) end
        for n,label in ipairs({"Confirm use","Back"}) do
            local pick=prompt.yes==(n==1)
            box(728,591+82*n,741,68,pick and active or charcoal)
            txt(745,611+82*n,label,pick and mint or ink,32,646,true)
        end
    elseif job then
        txt(730,400,names[job.id].." / "..short[job.r],ink,40,720,true)
        txt(730,511,fmt("%.1f s",job.finish-s.t),mint,55,600,true)
        box(730,614,735,18,line)
        local progress=math.clamp(1-(job.finish-s.t)/job.duration,0,1)
        if progress>0 then box(730,614,735*progress,18,mint) end
        txt(730,745,pad and "B  Cancel" or "Backspace  Cancel",amber,33,720)
    else
        for n,v in ipairs(categories) do
            txt(726+253*(n-1),382,v,n==tab and mint or faint,28,243,n==tab)
        end
        for n,k in ipairs(choices[tab]) do
            local y=435+71*(n-1)
            local disabled=plan(k)
            if n==row then box(716,y,771,63,active) box(716,y,5,63,mint) end
            txt(744,y+18,names[k],disabled and faint or ink,31,472,n==row)
            if k~=6 then txt(1350,y+18,"x"..s.stock[k],mint,30,114) end
        end
        if moving or armed then why="Stand still" end
        local detail=why
        if not why then
            detail=fmt("%.1fs  ",seconds)
            if amt then detail..=fmt("%.1f cover  %.1f left  %d%% risk",amt,s.open[region]-amt,risk[region][id])
            elseif id==8 then detail..="Pain relief"
            elseif id==9 then detail..="Restore function"
            elseif id==6 then detail..="Release TQ"
            elseif id==5 then detail..="Suppress bleed"
            else detail..="Secure wound" end
        end
        txt(728,747,detail,why and amber or ink,29,749)
        if not why then txt(728,814,(pad and "A" or "Enter").."   Use / "..short[region],mint,31,740,true) end
    end
    txt(37,918,pad and "D-pad Select    LB/RB Tabs    Y Log    B Back" or "W/S Region   Q/E Tabs   Up/Down Item   H Log   Backspace Back",faint,26,1468)
    txt(50,678,"Activity",mint,26,405,true)
    for i=1,2 do
        local msg=s.log[i]
        if msg and D.count()+#msg<356 then txt(50,683+61*i,msg,ink,#msg>35 and 22 or 25,605) end
    end
end

-- Read independent keyboard edges before mapped pad aliases. Do not double-use a held key.
local keys={{"W","left"},{"S","right"},{"UP","up"},{"DOWN","down"},{"Q","tab_left"},{"E","tab_right"},
    {"H","extra"},{BACK,"back"},{"RETURN","accept"},{"F6","trial"}}
I.bind("left",{"W"}) I.bind("right",{"S"}) I.bind("extra",{"H"}) I.bind("back",{BACK})
local keyboardUntil,skipFirst,peak,drawn=0,false,0,false
local function event()
    local action
    for _,b in ipairs(keys) do
        if raw.is_down(b[1]) then keyboardUntil=vise.perf.now_ms()+160 end
        if raw.just_pressed(b[1]) then action=b[2] end
    end
    if action then return action end
    if vise.perf.now_ms()<keyboardUntil then return end
    -- Ignore translated game actions from mouse clicks and simulated controller presses.
    for _,b in ipairs({{"B","back"},{"Y","extra"},{"DPAD_UP","up"},{"DPAD_DOWN","down"},
        {"DPAD_LEFT","left"},{"DPAD_RIGHT","right"},{"LB","tab_left"},{"RB","tab_right"},{"A","accept"},{"X","trial"}}) do
        if raw.pad_just_pressed(b[1]) then return b[2] end
    end
    return nil
end
local function dangerHeld()
    return raw.is_down("LMB") or raw.is_down("RMB") or raw.is_down("X") or raw.is_down("SPACE")
        or raw.pad_is_down("RT") or raw.pad_is_down("LT")
end
local function handle(a)
    if not a then return true end
    trace("key "..a.." "..(screen.replaying and "replay" or I.device()))
    local delta=(a=="up" or a=="left" or a=="tab_left") and -1 or 1
    if a=="back" then
        if prompt then prompt=nil trace("warning dismissed")
        elseif history then history=nil
        elseif job then cancel("back")
        else reason="back" return false end
    elseif prompt then
        if a=="up" or a=="down" then prompt.yes=(a=="up") trace("confirm focus="..tostring(prompt.yes))
        elseif a=="accept" then
            local yes=prompt.yes prompt=nil
            if yes then begin(true) else trace("safe back") end
        end
    elseif a=="extra" then
        if history then history=nil else history=1 end
        trace("history="..tostring(history))
    elseif history then
        if a=="up" or a=="down" then history=math.clamp(history+delta,1,#s.log) end
    elseif job then return true
    elseif a=="trial" then reset(not s.fixture) s.fixture=s.tq[3]~=nil trace("case reset")
    elseif a=="left" or a=="right" then region=(region-1+delta)%6+1
    elseif a=="tab_left" or a=="tab_right" then tab=(tab-1+delta)%3+1 row=1
    elseif a=="up" or a=="down" then row=(row-1+delta)%#choices[tab]+1
    elseif a=="accept" then begin(false) end
    trace("selected "..regions[region].." / "..names[choices[tab][row]])
    return true
end
function screen:_opened()
    skipFirst,peak,drawn,reason=true,0,false,nil
    release=false
    if not s then reset(false) end
    local w,h=game.screen()
    trace(fmt("open %sx%s pad=%s backend=%s",tostring(w),tostring(h),raw.pad_type(),tostring(D.backend())))
end
function screen:_closed()
    cancel(reason or "focus lost")
    prompt,history=nil,nil
    release=true nextCheck=tickTime+1250
    trace(fmt("closed %s peak=%d",reason or "focus lost",peak))
end
-- Defer settlement until the kit has handled any incoming focus event.
-- Consume each interval once, even if a close skips the screen update.
local elapsedCare=0
local function settle()
    local dt=elapsedCare
    elapsedCare=0
    if s and dt>0 then advance(dt) end
end
function screen:update()
    if skipFirst then skipFirst=false event() settle() return true end
    if locked then reason="draw fault" return false end
    if blocked then event() return true end
    if raw.just_pressed("LMB") then trace("mouse press ignored / no pointer") end
    local action=event()
    if action=="back" and job and not history and not prompt then
        cancel("back")
        settle()
        return true
    end
    settle()
    return handle(action)
end
function screen:draw()
    local ok,err=pcall(draw)
    if not ok then locked=true trace("draw fault "..tostring(err)) return end
    peak=math.max(peak,D.count())
    if D.backend()~="game" then locked=true trace("no game rendering / closing") return end
    if not drawn and D.count()>0 then drawn=true trace("draw "..tostring(D.backend()).." pieces="..D.count().." anatomy="..tostring(lastPicture~=nil)) end
end
local function close(why)
    if UI.is_open(screen) then reason=why UI.unfocus(screen) end
end
local function forget(why)
    elapsedCare=0
    close(why)
    if s then trace("discard "..why) end
    previous,actor,s,generation=nil,nil,nil,nil
end
local function read(name,sig,...)
    local ok,v=pcall(N.call,name,sig,...)
    if ok then return v end
    error(name.." unavailable")
end
local function sampleWorld()
    if read("CAMERA::IS_SCREEN_FADED_OUT","->b") or read("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b") then
        forget("fade or switch") return false
    end
    local p=read("PLAYER::PLAYER_PED_ID","->h")
    if not p or not N.handle_valid(p) or not read("ENTITY::DOES_ENTITY_EXIST","h->b",p) then forget("no actor") return false end
    local hp=read("ENTITY::GET_ENTITY_HEALTH","h->i32",p)
    if not hp or hp<=0 then forget("death or missing HP") return false end
    local model=read("ENTITY::GET_ENTITY_MODEL","h->u64",p)
    local gen=vise.gameui.generation()
    local now=read("MISC::GET_GAME_TIMER","->i32")
    local wall=vise.perf.now_ms()
    if not now or not model then forget("sample missing") return false end
    tickTime=now
    if actor and (actor~=p or generation~=gen or previous.model~=model or now<previous.g) then
        forget("actor, clock or bridge changed") return false
    end
    local dt=previous and now-previous.g or 0
    local gap=previous and wall-previous.wall or 0
    local lost=previous and hp<previous.hp
    previous={g=now,wall=wall,model=model,hp=hp}
    actor,generation=p,gen
    local freeze=gap>500 or dt>500 or dt<=0
    if gap>500 or dt>500 then trace(fmt("gap wall=%d game=%d skipped",math.floor(gap),dt)) end
    if blocked~=freeze then blocked=freeze trace("clock hold="..tostring(freeze)) end
    if UI.is_open(screen) or now<nextCheck then
        local speed=read("ENTITY::GET_ENTITY_SPEED","h->f32",p)
        local shot=read("PED::IS_PED_SHOOTING","h->b",p)
        local melee=read("PED::IS_PED_IN_MELEE_COMBAT","h->b",p)
        local rag=read("PED::IS_PED_RAGDOLL","h->b",p)
        local changed=moving~=(speed>.35) or armed~=(shot or melee or rag)
        moving,armed=speed>.35,shot or melee or rag
        if changed or lost then
            trace(fmt("focus=%s speed=%.2f shot=%s melee=%s rag=%s loss=%s",tostring(UI.is_open(screen)),speed,tostring(shot),tostring(melee),tostring(rag),tostring(lost)))
        end
        if job and (moving or armed or lost) then cancel("movement, combat or HP loss") end
    end
    elapsedCare=if s and not blocked then dt/1000 else 0
    return true
end
local function reportProgress()
    if s and UI.is_open(screen) and s.t>=sample then
        sample=math.floor(s.t)+1
        trace(fmt("rate=%.3f remaining=%.2f history=%s sprites=%d",rate(),job and job.finish-s.t or 0,tostring(history~=nil),peak))
    end
end
local last=vise.perf.now_ms()
local ready,wasToggle=false,false
local function tick()
    if locked then close("fault") return end
    if not N.available() then forget("offline") return end
    local now=vise.perf.now_ms()
    local elapsed=math.clamp((now-last)/1000,0,.25) last=now
    if not ready then
        ready=true
        trace("tick ready pad="..raw.pad_type())
    end
    local heldKey=raw.is_down(KEY)
    local combo=#PAD>0
    for _,k in ipairs(PAD) do combo=combo and raw.pad_is_down(k) end
    heldKey=heldKey or combo
    local toggle=heldKey and not wasToggle
    wasToggle=heldKey
    if not s and not toggle and not release then return end
    local valid=sampleWorld()
    if toggle then
        if UI.is_open(screen) then close("toggle")
        elseif valid and not release and not dangerHeld() then UI.focus(screen)
        else trace("open skipped") end
    end
    if UI.is_open(screen) or release then
        UI.tick(elapsed)
        if release then
            local held=dangerHeld() or raw.is_down(KEY)
            for _,key in ipairs(keys) do if raw.is_down(key[1]) then held=true end end
            for _,key in ipairs({"A","B","X","Y","LB","RB","DPAD_UP","DPAD_DOWN","DPAD_LEFT","DPAD_RIGHT"}) do
                if raw.pad_is_down(key) then held=true end
            end
            if held then I.block_game() else release=false trace("input released") end
        end
    end
    settle()
    reportProgress()
end
-- Optional trial driver goes here.
vise.on_tick(function()
    local ok,err=pcall(tick)
    if not ok and not locked then
        locked=true
        trace("disabled "..tostring(err))
        close("fault")
    end
end)
vise.on_unload(function()
    forget("unload")
    if lastPicture then pcall(vise.gameui.picture_release,lastPicture) end
    trace("unloaded")
end)
vise.log("ACE20 v5 ready / "..KEY.." or "..table.concat(PAD,"+").." / simulated only")
