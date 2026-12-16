// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_travellers_crossbow <- this.inherit("scripts/items/weapons/crossbow",{
    m={},
    function create(){this.crossbow.create();this.m.ID="weapon.oe_travellers_crossbow";this.m.Name="Traveller's Crossbow";
        this.m.Description="A crossbow with a light stock and a modest prod. A welcome burden on a long road, though its bolts arrive with less authority.";
        this.m.RegularDamage=35;
        this.m.RegularDamageMax=55;
        this.m.StaminaModifier=-5;
        this.m.Icon="old_exchange/travellers_crossbow_70x70.png";this.m.IconLarge="old_exchange/travellers_crossbow.png";this.m.ArmamentIcon="icon_oe_travellers_crossbow";
    }
});
