-- Experimental accounting for the offline bleeding trial. No host dependencies.
local Ledger={}
Ledger.__index=Ledger
local caps={.9,1,.3,.3,.5,.5} -- head, torso, L/R arms, L/R legs
local function finite(x)
    return type(x)=="number" and x>=0 and x<math.huge
end

function Ledger.rate(wounds,tourniquets)
    local sums={0,0,0,0,0,0}
    for _,w in ipairs(wounds) do
        local r=w.region
        assert(caps[r] and finite(w.open) and finite(w.weight))
        if r<3 or not tourniquets[r] then
            sums[r]=math.min(caps[r],sums[r]+w.open*w.weight)
        end
    end
    local body=math.min(1,sums[1]+sums[2])
    local limbs=math.min(1,sums[3]+sums[4]+sums[5]+sums[6])
    return (body+(1-body)*limbs)*25/3
end

function Ledger.new()
    return setmetatable({active=0,carry=0,nextTick=1000,rate=0,previous=nil,
        requested=0,confirmed=0,uncertain=0,ended=false},Ledger)
end

local function valid(s)
    return s and s.actor~=nil and s.model~=nil and finite(s.hp) and s.hp%1==0
        and finite(s.armor) and finite(s.game) and finite(s.wall)
end

local function same(a,b)
    return valid(b) and b.actor==a.actor and b.model==a.model
end

local function readNow(read)
    local ok,s=pcall(read)
    if ok and valid(s) then return s end
    return nil
end

function Ledger:finish(reason)
    self.ended=true
    self.previous=nil
    self.carry=0
    return {status=reason,active=self.active}
end

-- nextRate is the rate AFTER this observation. Elapsed time belongs to the old rate.
-- Pass nil as write to observe only. For a write, true is still subject to readback.
function Ledger:sample(read,nextRate,write)
    assert(finite(nextRate) and nextRate<=25/3+1e-8)
    if self.ended then return {status="ended",active=self.active} end
    local s=readNow(read)
    local prev=self.previous
    if not s then return self:finish("invalid sample") end
    if prev and not same(prev,s) then return self:finish("actor changed") end
    local event={status="baseline",active=self.active,hp=s.hp,armor=s.armor,
        before=self.rate,after=nextRate,requested=0}
    if s.reset then return self:finish(s.reset) end
    if not prev then
        if s.hp==0 then return self:finish("dead") end
        self.previous=s
        self.rate=nextRate
        return event
    end
    local dt,wall=s.game-prev.game,s.wall-prev.wall
    if dt<0 or wall<0 then return self:finish("clock reset") end
    event.wall=wall
    event.game=dt
    self.previous=s
    if s.hold or prev.hold or dt==0 or dt>500 or wall>500 then
        if s.hp==0 then return self:finish("dead") end
        event.status="hold"
        event.reason=s.hold or prev.hold or (dt==0 and "paused" or "gap")
        self.rate=nextRate
        if nextRate==0 then self.carry=0 end
        return event
    end
    event.dh=s.hp-prev.hp
    event.da=s.armor-prev.armor
    -- A negative delta alone cannot establish an injury, region, cause or bullet count.
    event.signal=if event.dh<0 then "possible" elseif event.dh>0 then "gain"
        elseif event.da<0 then "armor" elseif event.da>0 then "refill" else "flat"
    if s.hp==0 then
        self:finish("dead")
        event.status="dead"
        return event
    end
    self.active+=dt
    event.active=self.active
    event.status="sample"
    self.carry+=self.rate*dt/1000
    local changed=self.rate~=nextRate
    self.rate=nextRate
    if self.active<self.nextTick and not changed then return event end
    if self.active>=self.nextTick then self.nextTick+=1000 end
    local due=math.floor(self.carry+1e-8)
    self.carry=if nextRate==0 then 0 else math.max(0,self.carry-due)
    event.status="settle"
    if due==0 then return event end
    due=math.min(due,s.hp)
    event.requested=due
    self.requested+=due
    if not write then
        event.status="observe"
        return event
    end
    -- A change inside the read/write boundary cannot be reliably separated.
    -- Discard uncertain work and require a new trial. Never retry a requested debit.
    local function ambiguous(reason)
        self.uncertain+=due
        self:finish(reason)
        event.status="ambiguous"
        event.reason=reason
        return event
    end
    local latest=readNow(read)
    if not same(s,latest) or latest.hold or latest.reset or latest.hp~=s.hp or latest.armor~=s.armor
        or latest.game~=s.game or latest.wall<s.wall or latest.wall-s.wall>100 then
        return ambiguous("precheck")
    end
    local target=latest.hp-due
    local ok,accepted=pcall(write,latest,target)
    local result=readNow(read)
    if same(s,result) then
        event.readHp=result.hp
        event.readArmor=result.armor
    end
    if not ok or accepted~=true or not same(s,result) or result.reset
        or (result.hold and target>0) or result.hp~=target or result.armor~=s.armor
        or result.game~=latest.game or result.wall<latest.wall or result.wall-latest.wall>100 then
        return ambiguous("readback")
    end
    self.previous=result
    self.confirmed+=due
    event.status="confirmed"
    if target==0 then self:finish("fatal") event.status="fatal" end
    return event
end

return Ledger
