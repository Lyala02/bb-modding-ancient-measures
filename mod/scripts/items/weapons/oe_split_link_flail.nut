// Generated from tools/catalogue.py; fixed profiles survive native reconstruction.
this.oe_split_link_flail <- this.inherit("scripts/items/weapons/flail",{
    m={},
    function create(){this.flail.create();this.m.ID="weapon.oe_split_link_flail";this.m.Name="Split-Link Flail";
        this.m.Description="A short, closely fitted chain carries a broad iron head. Less wild in its swing than most flails, and every bit as tiresome to carry.";
        this.m.RegularDamage=30;
        this.m.RegularDamageMax=45;
        this.m.ChanceToHitHead=15;
        this.m.StaminaModifier=-8;
        this.m.Icon="old_exchange/split_link_flail_70x70.png";this.m.IconLarge="old_exchange/split_link_flail.png";this.m.ArmamentIcon="icon_oe_split_link_flail";
    }
});
