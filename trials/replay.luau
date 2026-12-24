-- Insert only in a disposable build. Uses the panel's own action handler.
-- Never sends game input. A physical command aborts further scripted steps.
do
    local unloadOnly=false
    local normalTick, normalEvent = tick, event
    local start=vise.perf.now_ms()
    local stage, due, command = "waiting",0,nil
    local current, occupied = 0,false
    local function stop(result)
        screen.replaying=false
        tick, event=normalTick, normalEvent
        trace("replay "..result)
        close("replay end")
    end
    local function step(label,button,delay,ok)
        if not ok then error("unexpected state at "..label) end
        trace("replay check "..label)
        command=button
        due=s.t+delay
        current+=1
    end
    local function run()
        if unloadOnly then
            if current==0 then step("reserve before unload","accept",1,region==3 and tab==1 and row==1)
            elseif current==1 then step("unload pending",nil,9,job and job.id==1 and s.stock[1]==3)
            else stop("missed unload window") end
            return
        end
        if current==0 then step("original","trial",1,s.hp>0 and not s.tq[3])
        elseif current==1 then step("tourniquet","tab_right",.6,s.tq[3] and region==3 and s.stock[8]==2)
        elseif current==2 then step("procedures","tab_right",.6,tab==2)
        elseif current==3 then step("medication","accept",2,tab==3 and row==1)
        elseif current==4 then step("default back","accept",1,prompt and not prompt.yes and prompt.delay and not prompt.again)
        elseif current==5 then step("no cost","accept",.6,not prompt and not job and s.stock[8]==2)
        elseif current==6 then step("select confirm","up",.6,prompt and not prompt.yes)
        elseif current==7 then step("confirm","accept",6,prompt and prompt.yes)
        elseif current==8 then step("queued","accept",4,not job and s.stock[8]==1 and #s.meds==1 and not s.meds[1].start and effects()==0)
        elseif current==9 then step("repeat and delay","accept",1,prompt and prompt.again and prompt.delay and not prompt.yes)
        elseif current==10 then step("repeat declined","tab_left",.6,not prompt and not job and #s.meds==1 and s.stock[8]==1)
        elseif current==11 then step("procedures again","down",.6,tab==2)
        elseif current==12 then step("remove","accept",8,row==2 and s.tq[3])
        elseif current==13 then step("released",nil,31,not job and s.stock[5]==2 and not s.tq[3] and s.meds[1].start and rate()==1.25 and effects()>0)
        elseif current==14 then step("relief active","extra",2,effects()>75 and medLabel(s.meds[1])=="active" and region==3 and s.open[6]==1)
        elseif current==15 then step("history","down",.6,history==1)
        elseif current==16 then step("scroll","back",.6,history==2)
        elseif current==17 then step("history dismissed","tab_left",.6,not history)
        elseif current==18 then step("field","accept",2,tab==1 and row==1)
        elseif current==19 then
            step("focus handoff",nil,0,job and job.id==1 and s.stock[1]==3)
            stage="handoff"
            vise.events.emit("vise.ui_kit.focus",{owner="ace20-replay"})
        end
    end
    event=function()
        local input=normalEvent()
        if input then occupied=true return nil end
        local out=command
        command=nil
        return out
    end
    local function drive()
        local age=vise.perf.now_ms()-start
        if age>100000 then stop("timeout") return end
        if stage=="waiting" then
            if age<2000 then return end
            if s or release or dangerHeld() or raw.is_down(KEY) then stop("busy") return end
            if not N.available() or not sampleWorld() or blocked then return end
            screen.replaying=true
            UI.focus(screen)
            stage="running"
            due=.5
        elseif stage=="running" then
            if occupied or not s or not UI.is_open(screen) or moving or armed or dangerHeld() then stop("interrupted") return end
            if not blocked and s.t>=due and not command then run() end
        elseif stage=="handoff" then
            if not UI.is_open(screen) and not release then
                assert(not job and s and s.stock[1]==4 and s.open[3]==1 and s.stock[8]==1,"focus refund")
                stop("PASS")
                return
            end
            if s and s.t-due>1 then stop("focus event missed") return end
        end
    end
    tick=function()
        normalTick()
        local ok,err=pcall(drive)
        if not ok then stop("FAIL "..tostring(err)) end
    end
end
