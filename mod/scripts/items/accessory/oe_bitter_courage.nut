this.oe_bitter_courage <- this.inherit("scripts/items/accessory/oe_draught",{
    m={},function create(){this.oe_draught.create();this.m.ID="accessory.oe_bitter_courage";this.m.Name="Bitter Courage";this.m.Description="A dark mouthful that dulls the little doubts a sensible man takes into battle. It also dulls the hurry.";
        this.m.Icon="old_exchange/bitter_courage_70x70.png";this.m.OEDose=1;this.m.OEEffect="+10 Resolve; -5 Initiative.";
    }
});
