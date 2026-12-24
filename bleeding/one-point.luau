-- Bundled only with -OnePoint. A single manual trial, free play, nonlethal.
local helpers=require("vise_helpers")
writer=function(latest,target)
    if latest.hp<102 or latest.mission~=false or latest.cut or not latest.canDamage
        or latest.hp-target~=1 then return false end
    return helpers.set_entity_health(latest.actor,target,true,false)
end
