this.oe_long_breath <- this.inherit("scripts/items/accessory/oe_draught",{
    m={},function create(){this.oe_draught.create();this.m.ID="accessory.oe_long_breath";this.m.Name="Long Breath";this.m.Description="A sharp-smelling draught for a fight that will not end quickly. It lets the drinker keep working longer, though he is slower to begin.";
        this.m.Icon="old_exchange/long_breath_70x70.png";this.m.OEDose=2;this.m.OEEffect="+10 maximum Fatigue; -5 Initiative. Does not remove accumulated Fatigue.";
    }
});
