# GTA ACE Medical

A story-mode medical simulation in which a player tracks injuries and chooses treatment for the wounded part of the body.

## Language

**Protagonist**  
The playable character whose wounds and medical supplies are being tracked.

**Body region**  
One of the head, torso, left arm, right arm, left leg or right leg. A limb is an arm or a leg.  
_Avoid_ using a bone name for a whole region.

**Hit**  
A damaging impact on the protagonist, such as a gunshot, melee strike, landing or collision. A single hit can cause several losses of health and leave zero, one or several wounds.

**Possible hit**

A loss of health that may have come from an impact. The cause and affected body region can each be unknown.

**Inferred region**

The body region assigned to an injury when the hit's actual location is unknown. It stays with the injury across play sessions.

**Wound**  
An injury in a specific body region, with its own type, severity and treatment state. A wound can persist across play sessions.

**Wound group**

Open wounds of the same type and severity in one body region, shown together as a count. Each wound retains its own history and treatment state.

**Bleeding**  
Ongoing loss of health from an open wound. Bleeding can be fatal and can continue even while healing raises the protagonist’s health.

**Bleeding rate**

The health lost per second of active play from all bleeding wounds together, before counting any healing.

**Health**  
The protagonist’s remaining life. In the MVP it also represents blood.  
_Avoid_ referring to a separate blood reserve.

**Healing**  
Recovery of health through normal game mechanics such as eating or passive regeneration. Healing leaves wounds and their treatment state unchanged.

**Pain**

Discomfort in a body region caused by a wound or prolonged tourniquet use. Pain can persist after bleeding stops and can occur without bleeding.

**Perceived pain**

The pain the protagonist feels after temporary pain relief. An arm and a leg can have different levels of perceived pain.

**Stagger**

A brief stumble caused by severe pain. The protagonist recovers automatically.

**Delayed medication**

A spent medication item whose effect is waiting for the tourniquet on the selected limb to come off.

**Treatment**  
An action directed at an injury or its effects. A dressing applied to one region cannot treat a wound in another.

**Tourniquet**

A reusable item that temporarily stops bleeding from an injured limb. Removing it allows any remaining open wounds on that limb to bleed again.

**Dressing**

A single-use item that covers part of a wound, a whole wound or several wounds in one body region. Field, packing, elastic and hemostatic dressings differ in coverage and reopening risk.

**Coverage**

The amount of a wound protected by a dressing. Any uncovered portion can continue to bleed.

**Reopening**

The loss of a dressing’s protection over a previously covered portion of a wound. The wound can reopen while a tourniquet still suppresses bleeding.

**Stitching**

A treatment that permanently secures bandaged wounds against reopening. It leaves lost health unchanged and gives no protection against new hits.

**Medical kit**  
The set of medical supplies available for treatment. Remaining quantities persist across play sessions.

