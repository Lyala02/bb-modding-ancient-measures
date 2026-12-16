this.oe_guards_cordial <- this.inherit("scripts/items/accessory/oe_draught",{
    m={},function create(){this.oe_draught.create();this.m.ID="accessory.oe_guards_cordial";this.m.Name="Guard's Cordial";this.m.Description="A heavy, sour cordial favoured by guards who expect to hold their ground. Getting out of the way takes some thought.";
        this.m.Icon="old_exchange/guards_cordial_70x70.png";this.m.OEDose=3;this.m.OEEffect="+3 Melee Defence; -10 Initiative.";
    }
});
