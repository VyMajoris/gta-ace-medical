local Ledger=require("./ledger")
local function near(a,b)
    assert(math.abs(a-b)<1e-7,tostring(a).." expected "..tostring(b))
end
local function wound(r,w,open) return {region=r,weight=w,open=open or 1} end
local function rate(...) return Ledger.rate({...},{}) end
local arm=wound(3,.1)
local leg=wound(6,.05)
local both=rate(arm,leg)
local lower=Ledger.rate({arm,leg},{[3]=true})
near(both,1.25) near(lower,5/12)
near(rate(wound(3,.2)),100/60)
near(rate(wound(3,.2),wound(3,.2)),100/40)
near(rate(wound(3,.2),wound(4,.2)),100/30)
near(rate(wound(1,1)),7.5)
near(rate(wound(1,.25),wound(3,.1),wound(5,1)),(.25+.75*.6)*25/3)
near(rate(wound(2,1),arm),100/12)
near(rate(wound(6,0),wound(3,.2,.5)),5/6)
near(rate(wound(3,1),wound(4,1),wound(5,1),wound(6,1)),100/12)
print("PASS regional caps, diminishing returns and partial dressings")

local function host(hp)
    local w={ledger=Ledger.new(),writes=0,s={actor=1,model=9,game=0,wall=0,armor=150,hp=hp or 100}}
    function w:step(ms,nextRate,opts)
        opts=opts or {}
        self.s.game+=ms
        self.s.wall+=opts.wall or ms
        local n=0
        local function read()
            n+=1
            if opts.before and n==2 then opts.before(self.s) end
            if opts.after and n==3 then opts.after(self.s) end
            if opts.fail==n then error("bad read") end
            return table.clone(self.s)
        end
        local function write(current,target)
            self.writes+=1
            assert(self.s.hp==current.hp and target<current.hp and target>=0)
            if opts.refused then return false end
            self.s.hp=target
            if opts.fault then error("writer failed after change") end
            return true
        end
        if opts.observe then return self.ledger:sample(read,nextRate,nil) end
        return self.ledger:sample(read,nextRate,write)
    end
    assert(w:step(0,both).status=="baseline")
    return w
end

local w=host()
for sec=1,154 do
    local r=if sec>12 and sec<=24 then lower else both
    w:step(500,r)
    if sec==4 then w.s.hp+=32 end
    if sec==9 then w.s.hp+=50 end
    local after=if sec==12 then lower elseif sec==24 then both elseif sec==154 then 0 else r
    local e=w:step(500,after)
    assert(e.signal==((sec==4 or sec==9) and "gain" or "flat"))
    if sec==4 then assert(w.s.hp==127) end
    if sec==9 then assert(w.s.hp==171) near(w.ledger.carry,.25) end
    if sec==12 then
        assert(w.s.hp==167)
        w:step(0,lower,{wall=22000})
        w:step(6500,lower)
        assert(w.ledger.active==12000 and w.s.hp==167)
    end
    if sec==24 then assert(w.s.hp==162) end
    if sec==152 then assert(w.s.hp==2) end
    if sec==153 then assert(w.s.hp==1) near(w.ledger.carry,.25) end
    if sec==154 then assert(e.status=="fatal" and w.s.hp==0) end
end
assert(w.ledger.carry==0 and w.s.armor==150 and w.ledger.confirmed==182)
local calls=w.writes
w.s.hp=160
assert(w:step(500,both).status=="ended" and w.writes==calls)
print("PASS decision replay 127, 171, 167, 162, 2, 1, 0 and no debit on respawn")

for _,oops in ipairs({
    {before=function(s)s.hp+=32 end},{before=function(s)s.actor=2 end},
    {before=function(s)s.hold="protected" end},{before=function(s)s.armor=0 end},
    {after=function(s)s.hp-=5 end},{after=function(s)s.hp+=32 end},
    {after=function(s)s.armor-=1 end},{after=function(s)s.model=11 end},
    {fail=2},{fail=3},{refused=true},{fault=true}
}) do
    w=host()
    w:step(500,both)
    local e=w:step(500,both,oops)
    assert(e.status=="ambiguous" and w.ledger.uncertain==1 and w.ledger.confirmed==0)
    local n=w.writes
    if oops.before or oops.fail==2 then assert(n==0) end
    assert(w:step(500,both).status=="ended" and w.writes==n)
end
w=host()
w:step(500,both)
w.s.hp-=21
local e=w:step(500,both)
assert(e.dh==-21 and e.status=="confirmed" and e.readHp==78)
w.s.hp-=17
assert(w:step(25,both).dh==-17 and w:step(25,both).dh==0)
print("PASS separate hits, ownership changes, refusals and ambiguous overlaps")

w=host()
w:step(500,both)
w.s.hold="protected" w:step(400,both)
w.s.hp=130 w:step(200,both)
w.s.hold=nil
assert(w:step(25,both).signal==nil and w.ledger.active==500)
near(w.ledger.carry,.625)
w:step(400,lower)
assert(w.s.hp==129) near(w.ledger.carry,.125)
w:step(100,0)
assert(w.ledger.carry==0)
w.s.actor=2
assert(w:step(25,both).status=="actor changed")
print("PASS protected baseline, mid-second settlement, clear and switch")

-- Source deltas from memory/trials.csv. Intervening ticks are synthetic.
local function observed(hp,armor,events)
    w=host(hp)
    w.s.armor=armor
    w.ledger.previous.armor=armor
    for _,row in ipairs(events) do
        local dt=row[1]-w.s.game
        while dt>250 do w:step(250,both,{observe=true}) dt-=250 end
        w.s.hp=row[2] w.s.armor=row[3]
        local change=w:step(dt,both,{observe=true})
        assert(change.signal==row[4],tostring(change.signal))
    end
    assert(w.writes==0 and w.ledger.confirmed==0)
end
observed(138,0,{{6986,170,0,"gain"},{12018,220,0,"gain"}})
observed(220,150,{{25,220,110.8,"armor"},{903,220,94.90989,"armor"},{1310,220,67.56084,"armor"},
    {1683,220,40.54106,"armor"},{2633,220,26.63066,"armor"},{3053,220,14.85319,"armor"},
    {8869,220,0,"armor"},{9103,191,0,"possible"},{10507,152,0,"possible"}})
observed(102,0,{{74,10,0,"possible"},{109,0,0,"possible"}})
print("PASS no-write food, seven armor drops, two losses and fatal fall")
