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
Ongoing loss of health caused by an active wound.

**Health**  
The protagonist’s remaining life. In the MVP it also represents blood.  
_Avoid_ referring to a separate blood reserve.

**Healing**  
Recovery of health through normal game mechanics such as eating. Eating leaves the wounds and their treatment state unchanged.

**Treatment**  
An action directed at an injury or its effects. A dressing applied to one region cannot treat a wound in another.

**Medical kit**  
The set of medical supplies available for treatment. Remaining quantities persist across play sessions.

