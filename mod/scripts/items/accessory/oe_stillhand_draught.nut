this.oe_stillhand_draught <- this.inherit("scripts/items/accessory/oe_draught",{
    m={},function create(){this.oe_draught.create();this.m.ID="accessory.oe_stillhand_draught";this.m.Name="Stillhand Draught";this.m.Description="A bitter dose sold to men who make their living at a distance. It settles the hands, and does rather less for a close fight.";
        this.m.Icon="old_exchange/stillhand_draught_70x70.png";this.m.OEDose=0;this.m.OEEffect="+5 Ranged Skill; -5 Melee Skill.";
    }
});
