-- One session, with fresh cases between scenarios.
local function tap(k) button("pad"..k) end
frame(25,{padLB=true,padDPAD_DOWN=true}) frame(25)
assert(UI.is_open(screen) and region==3 and tab==1 and row==1)
tap("DPAD_RIGHT") tap("DPAD_RIGHT") tap("DPAD_RIGHT") assert(region==6)
tap("DPAD_LEFT") tap("DPAD_LEFT") tap("DPAD_LEFT") assert(region==3)
tap("A") tap("B") assert(not job and s.stock[1]==4)
tap("Y") tap("DPAD_DOWN") assert(history==2) tap("B") assert(not history)
tap("X") tap("LB") tap("A") assert(prompt and prompt.delay and not prompt.yes)
tap("A") assert(not prompt and s.stock[8]==2)
tap("A") tap("DPAD_UP") tap("A")
for i=1,10 do frame(500) end
assert(s.stock[8]==1 and not s.meds[1].start)
tap("A") assert(prompt and prompt.again and not prompt.yes) tap("B")
tap("LB") tap("DPAD_DOWN") tap("A")
for i=1,14 do frame(500) end
assert(s.meds[1].start and s.stock[5]==2 and s.stock[8]==1)
tap("B") assert(not UI.is_open(screen) and not release)
print("simulated controller path passed")
button("K") button("F6")
assert(not s.tq[3])
for _,interrupt in ipairs({"focus","cancel"}) do
    button("RETURN")
    for _=1,23 do frame(500) end
    assert(math.abs(job.finish-s.t-.475)<.0001)
    if interrupt=="focus" then vise.events.emit("vise.ui_kit.focus",{owner="other"}) end
    frame(500,if interrupt=="cancel" then {BACK=true} else {})
    assert(not job and s.stock[1]==4 and s.open[3]==1)
    assert(UI.is_open(screen)==(interrupt=="cancel"))
    print("passed final frame",interrupt)
    frame(25)
    if not UI.is_open(screen) then button("K") end
end
button("RETURN")
local t,hp,left=s.t,s.hp,job.finish-s.t
frame(0,nil,20000)
frame(3000)
assert(s.t==t and hp==s.hp and job.finish-s.t==left)
button("H")
for _=1,24 do frame(500) end
assert(history and s.stock[1]==3 and not job and s.open[3]==0 and s.open[6]==1)
button("BACK") assert(not history and UI.is_open(screen))
print("passed pause, stall, completion in history")
button("F6") button("F6") button("K")
button("K")
for _,kind in ipairs({"sw","fade","hp","actor","bridge"}) do
 button("RETURN")
 assert(job and s.stock[1]==3)
 local was=s
 local old=fake[kind]
 fake[kind]=if type(old)=="boolean" then true elseif kind=="hp" then 0 else old+1
 frame(25)
 assert(not s and not job and not UI.is_open(screen) and was.stock[1]==4)
 fake[kind]=old
 frame(25)
 button("K")
 assert(s and s~=was and s.stock[1]==4 and #s.log==2)
 print("passed fresh fixture",kind)
end
button("RETURN")
frame(25,{H=true})
frame(25,{H=true,K=true})
assert(not UI.is_open(screen) and release and not job and s.stock[1]==4)
frame(250,{H=true})
assert(release)
frame(25) assert(not release)
print("held H / K close guard passed")
button("K") button("RETURN")
local oldPatient=s
for _,f in ipairs(callbacks) do f() end
assert(not job and not UI.is_open(screen) and not s and oldPatient.stock[1]==4)
print("unload while treating passed")
